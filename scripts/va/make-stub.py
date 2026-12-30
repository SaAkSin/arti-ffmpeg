"""Makes a stand-in for libva and libva-drm: C code that opens the real ones when they are first needed.

FFmpeg is linked with this instead of with libva, so its libraries also open on computers without VA-API. Then
vaGetDisplayDRM returns NULL, and FFmpeg says that there is no such device.
Usage: make-stub.py <directory of FFmpeg's sources> <file to write>
"""
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1])
names = set()
for directory in ("libavutil", "libavcodec", "libavfilter"):
    for file in (source / directory).rglob("*vaapi*.[ch]"):
        names.update(re.findall(r"\b(va[A-Z]\w*)\s*\(", file.read_text(encoding="utf-8")))
# X11 and Windows
names -= {"vaGetDisplay", "vaGetDisplayWin32"}
# configure looks for these.
names |= {"vaInitialize", "vaGetDisplayDRM"}
names = sorted(names)

lines = [
    "/* Made by make-stub.py. x86-64 only. */",
    "#include <dlfcn.h>",
    "#include <pthread.h>",
    "",
    "/* What a function that is not there returns: NULL for the display, an error for the rest, which nobody calls",
    "   without a display. */",
    "static long none(void) { return 0; }",
    "static long unknown(void) { return 0x14; /* VA_STATUS_ERROR_UNIMPLEMENTED */ }",
    '__attribute__((visibility("hidden"))) void *arti_va[%d];' % len(names),
    "static const char *const names[] = {",
]
lines += ['    "%s",' % name for name in names]
lines += [
    "};",
    "static pthread_once_t once = PTHREAD_ONCE_INIT;",
    "",
    "static void open_all(void)",
    "{",
    '    void *va = dlopen("libva.so.2", RTLD_NOW | RTLD_LOCAL);',
    '    void *drm = va ? dlopen("libva-drm.so.2", RTLD_NOW | RTLD_LOCAL) : 0;',
    "    for (int i = 0; i < %d; i++) {" % len(names),
    "        void *found = drm ? dlsym(va, names[i]) : 0;",
    "        if (!found && drm)",
    "            found = dlsym(drm, names[i]);",
    "        arti_va[i] = found ? found : i == %d ? (void *)none : (void *)unknown;" % names.index("vaGetDisplayDRM"),
    "    }",
    "}",
    "",
    '__attribute__((visibility("hidden"))) void arti_va_open(void) { pthread_once(&once, open_all); }',
    "",
    "/* The arguments stay where they are. Only the first call has to save them. */",
]
for index, name in enumerate(names):
    lines += [
        '__asm__(".text\\n.globl %s\\n.hidden %s\\n.type %s,@function\\n%s:\\n"' % ((name,) * 4),
        '        "endbr64\\n"',
        '        "movq arti_va+%d(%%rip), %%rax\\n"' % (index * 8),
        '        "testq %rax, %rax\\n"',
        '        "jz 1f\\n"',
        '        "jmp *%rax\\n"',
        '        "1: pushq %rdi\\n pushq %rsi\\n pushq %rdx\\n pushq %rcx\\n pushq %r8\\n pushq %r9\\n subq $8, %rsp\\n"',
        '        "call arti_va_open\\n"',
        '        "addq $8, %rsp\\n popq %r9\\n popq %r8\\n popq %rcx\\n popq %rdx\\n popq %rsi\\n popq %rdi\\n"',
        '        "jmp *arti_va+%d(%%rip)\\n"' % (index * 8),
        '        ".size %s, .-%s\\n");' % (name, name),
    ]
pathlib.Path(sys.argv[2]).write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"{len(names)} functions of libva")
