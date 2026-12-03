(defpackage :gl-editor.core.terminal.terminal-scroll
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
  (:import-from :gl-editor.core.editor.editor-state
                :editor-terminal)
  (:export
    :terminal-scroll-up
    :terminal-scroll-down))

(in-package :gl-editor.core.terminal.terminal-scroll)

(defun terminal-scroll-up (editor)
  (let* ((term (editor-terminal editor)))
    (decf (terminal-scroll-y term))
    (when (< (terminal-scroll-y term) 0)
      (setf (terminal-scroll-y term) 0))))

(defun terminal-scroll-down (editor)
  (let* ((term (editor-terminal editor))
         (total (length (terminal-lines term)))
         (line-h (glyph-atlas-line-height *atlas*))
         ;; MUST match renderer logic
         (visible (max 0 (floor (/ (- (terminal-viewport-height term)
                                      line-h)
                                   line-h)))))
    (incf (terminal-scroll-y term))
    (when (> (terminal-scroll-y term) (max 0 (- total visible)))
      (setf (terminal-scroll-y term)
            (max 0 (- total visible))))))
