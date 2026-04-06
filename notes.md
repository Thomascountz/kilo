## Setup
- `cc kilo.c -o kilo`: `-o` specifies the output file
- Makefile syntax:
  - `foo: foo.c`: `foo` is what we want and it depends on `foo.c`
  - `$(CC)`: Make expands to `cc` by default
  - `-Wall`: All warnings
  - `-Wextra`: More warnings
  - `-pedantic`: Even more warnings
  - `-std=c99`: Use C99 standard
- `make`
  - `make: 'foo' is up to date`: mtime of `foo` > `foo.c`
- `kilo.c:1:9: warning: a function declaration without a prototype is deprecated in all versions of C [-Wstrict-prototypes]`
  - Warning from writing `int main()` instead of `int main(void)`
## Entering Raw Mode
-
