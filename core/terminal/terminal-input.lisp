(defpackage :gl-editor.core.terminal.terminal-input
  (:use :cl :gl-editor.core.config)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-line-height
                :glyph-atlas-char-width)
  (:import-from :gl-editor.core.terminal.terminal-state
                :terminal
                :terminal-scroll-y
                :terminal-scroll-x
                :terminal-viewport-width
                :terminal-viewport-height
                :terminal-lines
                :terminal-input-line)
  (:import-from :gl-editor.core.terminal.terminal-backend
		:terminal-prompt)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-terminal)
  (:export
    :terminal-insert-char
    :terminal-backspace
    :terminal-submit-line))

(in-package :gl-editor.core.terminal.terminal-input)

(defun terminal-insert-char (editor ch)
  "Insert a single character CH into the terminal input line."
  (let* ((term   (editor-terminal editor))
         (line (terminal-input-line term)))

    (format t "~&Terminal input after insert: ~A~&"
        (terminal-input-line term))

    ;; CH is a character → convert to a 1‑char string
    (setf (terminal-input-line term)
          (concatenate 'string line (string ch)))))

(defun terminal-backspace (editor)
  (let* ((term (editor-terminal editor))
         (line (terminal-input-line term)))
    (when (> (length line) 0)
      (setf (terminal-input-line term)
            (subseq line 0 (1- (length line)))))))

;; terminal frontend logic
(defun terminal-submit-line (editor)
  (let* ((term    (editor-terminal editor))
         (lines (terminal-lines term))
         (old-len (length lines))
         (input (terminal-input-line term)))
    ;; push line
    ;;(vector-push-extend input lines)
    (vector-push-extend
     (concatenate 'string (terminal-prompt term) input)
     lines)
    (setf (terminal-input-line term) "")

    ;; compute visible-rows from current viewport
    (let* ((h (terminal-viewport-height term))
           (line-height (round (glyph-atlas-line-height *atlas*)))
           (visible-rows (max 0 (floor (/ (- h line-height) line-height))))
           (bottom-before (max 0 (- old-len visible-rows)))
           (bottom-after  (max 0 (- (length lines) visible-rows))))
      ;; only auto-scroll if we were at bottom before
      (when (= (terminal-scroll-y term) bottom-before)
        (setf (terminal-scroll-y term) bottom-after)))))
