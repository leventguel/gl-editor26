(defpackage :gl-editor.core.terminal.terminal-state
  (:use :cl)
  (:export :terminal
           :make-terminal
           :terminal-active-p
           "SETF TERMINAL-ACTIVE-P"
           :terminal-mode
           "SETF TERMINAL-MODE"
	   :terminal-backend-type
	   "SETF TERMINAL-BACKEND-TYPE"
	   :terminal-repl-package
	   "SETF TERMINAL-REPL-PACKAGE"
	   :terminal-program-path
	   "SETF TERMINAL-PROGRAM-PATH"
           :terminal-cursor-x
           "SETF TERMINAL-CURSOR-X"
           :terminal-cursor-y
           "SETF TERMINAL-CURSOR-Y"
           :terminal-scroll-x
           "SETF TERMINAL-SCROLL-X"
           :terminal-scroll-y
           "SETF TERMINAL-SCROLL-Y"
           :terminal-viewport
           "SETF TERMINAL-VIEWPORT"
           :terminal-viewport-x
           "SETF TERMINAL-VIEWPORT-X"
           :terminal-viewport-y
           "SETF TERMINAL-VIEWPORT-Y"
           :terminal-viewport-width
           "SETF TERMINAL-VIEWPORT-WIDTH"
           :terminal-viewport-height
           "SETF TERMINAL-VIEWPORT-HEIGHT"
           :terminal-lines
           "SETF TERMINAL-LINES"
           :terminal-input-line
           "SETF TERMINAL-LINE"))

(in-package :gl-editor.core.terminal.terminal-state)

(defstruct terminal
  active-p
  mode         ;; :repl or :terminal

  backend-type ;; :lisp-repl, :shell, :program
  repl-package ;; symbol naming the package for REPL evaluation
  program-path ;; pathname or string for external program backend

  cursor-x
  cursor-y
  scroll-x
  scroll-y

  viewport
  viewport-x
  viewport-y
  viewport-width
  viewport-height

  lines          ;; vector of strings (scrollback)
  input-line     ;; current input
  
  (prompt-lisp "CL-USER> ")
  (prompt-shell "$ ")
  (prompt-program "> "))
