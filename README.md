# GL Editor 26

GL Editor is an experimental text editor written in Common Lisp.

The project explores a document-centered editing architecture with support for
structured content, custom rendering, mathematical layout, and advanced cursor
movement beyond traditional plain-text editors.

## Features

- Common Lisp implementation
- OpenGL-based rendering
- Structured document model
- Experimental mathematical editing support
- Custom cursor and navigation system
- Unicode support
- Cross-platform development (Linux, Windows/WSL)

## Requirements

- SBCL
- Quicklisp
- OpenGL-capable system
- Required Common Lisp libraries as specified by the ASDF system definitions

## Running

The usual way to start the editor is:

```bash
./run2
```

from a shell in the project root directory.

Alternatively, start SBCL and invoke the editor manually:

```lisp
(gl-editor.app.main:run :mode :logical)
```

Other startup modes may be available depending on the current development
version.

## Building

After Quicklisp is installed:

```lisp
(load "~/quicklisp/setup.lisp")
(ql:quickload :gl-editor)
```

## Current Status

GL Editor is an active experimental project.

The architecture is still evolving and interfaces, file formats, commands, and
internal APIs may change without notice.

## License

This project is licensed under the MIT License.

See the LICENSE file for details.