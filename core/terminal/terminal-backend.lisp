(defpackage :gl-editor.core.terminal.terminal-backend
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
                :terminal-input-line
		:terminal-prompt-lisp
		:terminal-prompt-shell
		:terminal-prompt-program)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-terminal)
  (:export
   :terminal-print
   :terminal-backend-lisp
   :terminal-backend-shell
   :terminal-backend-program
   :terminal-prompt))

(in-package :gl-editor.core.terminal.terminal-backend)

(defun terminal-print (term string)
  (vector-push-extend string (terminal-lines term)))

(defun terminal-backend-lisp (term input)
  (let ((*package* (find-package (terminal-repl-package term))))
    (handler-case
        (terminal-print term (prin1-to-string (eval (read-from-string input))))
      (error (e)
        (terminal-print term (format nil "ERROR: ~A" e))))))

(defun terminal-backend-shell (term input)
  (let ((output (uiop:run-program input
                                  :output :string
                                  :error-output :string)))
    (terminal-print term output)))

(defun terminal-backend-program (term input)
  (let ((output (uiop:run-program (terminal-program-path term)
                                  :input input
                                  :output :string)))
    (terminal-print term output)))

(defun terminal-prompt (term)
  (case (terminal-backend-type term)
    (:lisp-repl   (terminal-prompt-lisp term))
    (:shell       (terminal-prompt-shell term))
    (:program     (terminal-prompt-program term))))
