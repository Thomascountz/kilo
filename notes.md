## Setup

- `cc kilo.c -o kilo`: `-o` specifies the output file
- Makefile syntax:
  - `foo: foo.c`: `foo` is what we want and it depends on `foo.c`
  - `$(CC)`: Make expands to `cc` by default
  - `-Wall`: Enables large set of common warnings
  - `-Wextra`: More warnings
  - `-pedantic`: Non-standard C warnings
  - `-std=c99`: Use C99 standard
- `make`
  - `make: 'foo' is up to date`: mtime of `foo` > `foo.c`
- `kilo.c:1:9: warning: a function declaration without a prototype is deprecated in all versions of C [-Wstrict-prototypes]`
  - Warning from writing `int main()` instead of `int main(void)`

## Entering Raw Mode

- `ssize_t read(int fildes, void *buf, size_t nbyte);`: Attempts to read `nbyte` bytes of data from the object referenced by the descriptor `fildes` into the buffer pointed to by `buf`. 
  - If successful, the number of bytes actually read is returned. Upon reading `EOF`, `0` is returned. Otherwise, a `-1` is returned and the global variable errno is set to indicate the `error`.
  - `EAGAIN`: The file was marked for non-blocking I/O, and no data were ready to be read.
- `atexit()` from `<stdlib.h>`: registers a function to call when the program exits
- `exit()` from `<stdlib.h>`: terminates the program with a status code (e.g. `1` for error)
- `perror()` from `<stdio.h>`: finds the error message corresponding to the current value of the global variable errno (intro(2)) and writes it, followed by a newline, to the standard error file descriptor.
  - `errno` from `<errno.h>`: When a system call detects an error, it returns an integer value indicating failure (usually `-1`) and sets the variable `errno` accordingly. Successful calls never set `errno`; once set, it remains until another error occurs. It should only be examined after an error. 
- `iscntrl()` from `<ctype.h>`: tests whether a char is a control character
- `termios.h` (see: man termios)
- Canonical mode ("cooked" mode): input is processed line-by-line. A line is delimited by `NL` (`\n`), `EOF` (`Ctrl-D`), or `EOL`. A read won't return until a full line is entered.
- Noncanonical mode: input bytes are not assembled into lines. Reads are satisfied based on `VMIN`/`VTIME` instead of waiting for a line delimiter. Signals and other processing may still be active.
- "Raw" mode: a completely unprocessed stream of bytes. No line buffering, no signals, no echoing, no character translation. Achieved by clearing all the relevant flags.
  - I read something about `cfmakeraw()`, but it's not mentioned in the tutorial.
- `struct termios`: holds terminal config flag fields as bitflags
  - `c_iflag`: input modes
    - `IXON`: enables start/stop output flow control. `STOP` (`Ctrl-S`) suspends output, `START` (`Ctrl-Q`) resumes it. These characters are consumed, not passed to the program.
    - `ICRNL`: translates received `CR` (`\r`, `Ctrl-M`) into `NL` (`\n`) on input
    - `BRKINT`: maps a break condition to `SIGINT`. Conventionally disabled for raw mode.
    - `INPCK`: enables input parity checking. Conventionally disabled for raw mode.
    - `ISTRIP`: strips the 8th bit from input bytes, forcing 7-bit ASCII. Conventionally disabled for raw mode.
  - `c_oflag`: output modes
    - `OPOST`: master switch for output processing. When unset, characters are transmitted as-is.
    - `ONLCR`: maps `NL` (`\n`) to `CR-NL` (`\r\n`) on output. Usually the only output processing enabled by default.
      - With this disabled, we must explicitly write `\r\n` via `printf()`.
  - `c_cflag`: hardware control modes
    - `CSIZE`: 2-bit field that controls how many data bits per character are sent over the line. 
      - Values are `CS5` (`00`) to `CS8` (`11`). `CS8` gives the full byte. 
      - Normally you'd clear the field first (`&= ~CSIZE`) then set the value (`|= CS8`), but since `CS8` sets both bits to `1`, the clear is redundant.
  - `c_lflag`: local modes
    - `ECHO`: when set, input characters are echoed back to the terminal
    - `ICANON`: when set, enables canonical (line-by-line) input with erase/kill editing. When unset, reads are satisfied directly from the input queue (noncanonical mode).
    - `ISIG`: when set, input is checked for `INTR` (`Ctrl-C`), `QUIT` (`Ctrl-\`), and `SUSP` (`Ctrl-Z`), and their corresponding signals are generated
    - `IEXTEN`: when set, enables recognition of `LNEXT` (`Ctrl-V`) and `DISCARD` (`Ctrl-O`)
  - `c_cc` (special characters): defines values for `EOF`, `KILL`, `INTR`, `LNEXT`, `VMIN`, `VTIME`, etc.
    - `VMIN`: minimum number of bytes a `read()` must receive before returning. Only used in noncanonical mode.
    - `VTIME`: read timeout in tenths of a second. Only used in noncanonical mode.
- `tcgetattr(fd, &termios)`: reads current terminal attributes into a struct
- `tcsetattr(fd, actions, &termios)`: applies modified terminal attributes
  - `TCSAFLUSH`: waits for pending output to drain, discards unread input, then applies
- `.clang-format`: configuration for `clang-format` formatter, often used with `clangd` language server.
- Escape codes: begin with a `27` byte (the esc key is `27`)

## Raw Input & Output
- Pointers: variables that hold memory addresses. 
  - `T *p` declares the variable `p` as a pointer to a value of type `T`. 
  - `&x` holds the address of whatever `x` is (the "address-of" operator).
  - `*p` dereferences the pointer, yielding the value at that address (the "dereference" operator)
  - `p->field` is shorthand for `(*p).field`, which dereferences `p` to get the struct it points to, then accesses the `field` member.
  - `&p->field` is shorthand for `&( (*p).field )`, which gets the _address_ of the _field_ within the struct that `p` points to.
- Out-parameters: C functions can only return one value, so the convention is to return `int` for success/error and write results through pointer args the caller passes in.
  - `int getWindowSize(int *rows, int *cols)`: caller declares `int r, c;` and passes `&r, &c`. The function writes via `*rows = val`.
- Macros
  - `#define NAME value` (object-like macro): replaces every occurrence of `NAME` with `value` (no type, no memory)
  - `#define NAME(arg) expr` (function-like macro): call sites are rewritten to the expression inline
  - Wrap args and the whole expression in parens to avoid operator precedence surprises
  - Inspect expansion with `clang -E file.c` (runs only the preprocessor)
- ASCII bit "flags"
  - `0 1 1 0 0 0 0 1` :  `97`  : `a`
  - `0 1 0 0 0 0 0 1` :  `65`  : `Shift-A` : `Shift` pulls bit 5 low
  - `0 0 0 1 1 1 1 1` : `0x1f` : ANDing anything with it forces bits 5, 6, 7 low
  - `0 0 0 0 0 0 0 1` :  `1`   : `Ctrl-A`  : `Ctrl` pulls bits 5, 6 low
- `ssize_t write(int fildes, const void *buf, size_t nbyte);`: Attempts to write `nbyte` of data to the object referenced by the descriptor `fildes` from the buffer pointed to by `buf`.
  - Upon successful completion the number of bytes which were written is returned. Otherwise, a `-1` is returned and the global variable `errno` is set to indicate the error.
- ANSI escape sequences: Standard escape codes are prefixed with Escape (`\x1b`) followed by opening square bracket (`[`) (CSI), followed by the command. The command is optionally preceded by parameters. Multiple parameters are delimited by a semi-colon (`;`)
  - `\x1b`: Escape (`ESC`) character; decimal `27`
  - `\x1b[`: ANSI mode control sequence introducer (CSI)
  - ED - Erase In Display (`ESC[PsJ`): Erases some or all of the characters, according to the parameter
    - `0`: Erase from the cursor to end of screen, inclusive
    - `1`: Erase from start of screen to cursor, inclusive
    - `2`: Erase all of the display; the cursor does not move
  - CUP - Cursor Position (`ESC[Pn;PnH`): Moves the cursor to the position specified by the parameters. 
    - First `Pn`: The `line` position
    - Second `Pn`: The `column` position
    - There is no documented behavior for causing the cursor to go off-screen
  - CUU - Cursor Up (`ESC[PnA`): Move up; stops at margin
  - CUD - Cursor Down (`ESC[PnB`): Move down; stops at margin
  - CUF - Cursor Forward (`ESC[PnC`): Move left; stops at margin
  - CUB - Cursor Backward (`ESC[PnD`): Move right; stops at margin
  - DSR - Device Status Report (`ESC[Psn`): The DSR sequence requests the terminal to report its status. `Ps` specifies the type of status report. The terminal responds by sending an ANSI escape sequence back to the host.
      - `ESC[5n`: "Operating Status" (imok: `ESC[0n`, sick: `ESC[3n`)
      - `ESC[6n`: "Cursor Position Report" (see CPR)
        - CPR - Cursor Position Report (`ESC[Pl;PcR`): "The terminal indicates that the cursor is currently at line `Pl`, column `Pc`."
          - The CPR response is 8 bytes for a 2-digit-by-2-digit terminal: `\x1b`, `[`, `8`, `0`, `;`, `8`, `0`, `R`. The buffer must be 9 bytes because the loop condition `i < sizeof(buf) - 1` reserves the last slot for `'\0'`. With `buf[8]`, the loop exits after 7 bytes (`i < 7` fails when `i == 7`), so the `R` is never read and stays in stdin, corrupting the next read.
  - [VT100](https://en.wikipedia.org/wiki/VT100) is supported by most modern terminal emulators
    - [VT100 Users Guide - Chapter 3: Programmer Information](https://vt100.net/docs/vt100-ug/chapter3.html)
  - [ncurses](https://en.wikipedia.org/wiki/Ncurses) uses a `terminfo` database to figure out escape sequences for a given terminal
- `int ioctl(int fildes, unsigned long request, ...)` from `<sys/ioctl.h>`: manipulates device parameters of special files (e.g. terminals). Returns `-1` on error.
  - `<sys/ioccom.h>`: Window/terminal size structure. This information is stored by the kernel in order to provide a consistent interface, but is not used by the kernel.
  - `request` is a 32-bit code with four packed fields: direction (3 bits), param size (13 bits), group (8 bits), command number (8 bits)
    - `TIOCGWINSZ`: Put the window size information associated with the terminal in the `winsize` structure pointed to by `ws`. The window size structure contains the number of rows and columns (and pixels if appropriate) of the devices attached to the terminal.
- C strings: sequences of `char` bytes terminated by a null byte (`'\0'`). 
  - There is no string type; a "string" is a `char *` (or `char[]`) that ends with `'\0'`.
  - Sentinel value: a special value that marks the end of data. `'\0'` is the sentinel for C strings. String functions like `printf()` and `sscanf()` walk memory until they encounter it.
  - `sizeof(buf)`: compile-time operator; evaluates to the total size of the array in bytes. 
  - `&buf[n]`: address of element `n`, yielding a `char *` that points `n` bytes into the array.
- Debugging C on macOS:
  - `if (1 || condition)`: A trick for easily enabling (`1 ||`) and disabling (`0 ||`)  a condition during development.
  - `lldb`: macOS debugger equivalent to `gdb` on Linux. 
    - Compile with `-g -O0` to add debug symbols and disable optimizations so variables aren't optimized away.
    - `lldb file`: start lldb and run the given executable
    - `lldb --attach-pid/-p pid`: attach to a running process by its PID
    - `lldb --wait-for/-w --attach-name/-n name`: attach to a running process by its name, waiting for it to launch if necessary
    - Session commands:
      - `b function|file:line`: set a breakpoint at the start of a function or at a specific line in a file
      - `r`: run the program (or continue if already running)
      - `n`: step over to the next line of code
      - `s`: step into the next function call
      - `p variable`: print the value of a variable
      - `bt`: print the current call stack (backtrace)
      - `c`: continue running until the next breakpoint or program exit
  - `dtruss`: macOS equivalent of Linux's `strace`
    - Traces system calls. Requires `sudo` and is limited by SIP (System Integrity Protection).
  - Sanitizers: compile with `-fsanitize=address,undefined` to detect memory bugs (buffer overflows, use-after-free) and undefined behavior at runtime.
- `int sscanf(const char *restrict s, const char *restrict format, ...);` from `<stdio.h>`: reads data from the character string pointed to by `s`, according to the `format`. The results from such conversions are stored through the pointer arguments
  - Returns the number of items successfully parsed
  - Scanning stops when an input character does not match such a format character or when an input conversion cannot be made
  
```c
// /Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk/usr/include/sys/ttycom.h
struct winsize {
      unsigned short  ws_row;         /* rows, in characters */
      unsigned short  ws_col;         /* columns, in characters */
      unsigned short  ws_xpixel;      /* horizontal size, pixels */
      unsigned short  ws_ypixel;      /* vertical size, pixels */
};
```
