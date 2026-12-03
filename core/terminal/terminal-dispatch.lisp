(defpackage :gl-editor.core.terminal.terminal-dispatch
  (:use :cl :gl-editor.core.config)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-line-height
                :glyph-atlas-char-width)
  (:import-from :gl-editor.core.terminal.terminal-state
                :terminal
		:terminal-backend-type
		:terminal-repl-package
		:terminal-program-path
                :terminal-scroll-y
                :terminal-scroll-x
                :terminal-viewport-width
                :terminal-viewport-height
                :terminal-lines
                :terminal-input-line)
  (:import-from :gl-editor.core.terminal.terminal-backend
		:terminal-print
		:terminal-backend-lisp
		:terminal-backend-shell
		:terminal-backend-program)
  (:import-from :gl-editor.core.terminal.terminal-input
		:terminal-submit-line)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-terminal)
  (:export
    :terminal-handle-backend
    :terminal-submit))

(in-package :gl-editor.core.terminal.terminal-dispatch)

(defun terminal-handle-backend (editor)
  (let* ((term (editor-terminal editor))
         (backend-type (terminal-backend-type term))
         (input (terminal-input-line term)))

    (case backend-type
      (:lisp-repl   (terminal-backend-lisp term input))
      (:shell       (terminal-backend-shell term input))
      (:program     (terminal-backend-program term input))
      (otherwise    (terminal-print term "ERROR: Unknown backend")))))

(defun terminal-submit (editor)
  ;; backend first
  (terminal-handle-backend editor)

  ;; frontend second
  (terminal-submit-line editor))
