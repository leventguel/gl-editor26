(defpackage :gl-editor.commands.terminal-commands
  (:use :cl :gl-editor.core.config)
  (:import-from :gl-editor.core.editor.editor-state
		:editor-terminal)
  (:import-from :gl-editor.core.terminal.terminal-state
		:terminal-backend-type
		:terminal-repl-package
		:terminal-program-path
		:terminal-active-p)
  (:import-from :gl-editor.render.editor
		:recompute-editor-geometry
		:recompute-layout
		:terminal-clamp-scroll)
  (:export
   :start-repl
   :start-shell
   :start-program
   :terminal-set-backend))

(in-package :gl-editor.commands.terminal-commands)

(defun start-repl (editor)
  (let ((term (editor-terminal editor)))
    (setf (terminal-backend-type term) :lisp-repl)
    (setf (terminal-repl-package term) :cl-user)
    (setf (terminal-active-p term) t)
    (recompute-editor-geometry editor)
    (recompute-layout editor)
    (terminal-clamp-scroll editor)))

(defun start-shell (editor)
  (let ((term (editor-terminal editor)))
    (setf (terminal-backend-type term) :shell)
    (setf (terminal-active-p term) t)
    (recompute-editor-geometry editor)
    (recompute-layout editor)
    (terminal-clamp-scroll editor)))

(defun start-program (editor path)
  (let ((term (editor-terminal editor)))
    (setf (terminal-backend-type term) :program)
    (setf (terminal-program-path term) path)
    (setf (terminal-active-p term) t)
    (recompute-editor-geometry editor)
    (recompute-layout editor)
    (terminal-clamp-scroll editor)))

(defun terminal-set-backend (editor backend)
  (let ((term (editor-terminal editor)))
    (setf (terminal-backend-type term) backend)))
