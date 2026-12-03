(defpackage :gl-editor.editor.editor-init
  (:use :cl :gl-editor.core.config :gl-editor.fonts.glyph-atlas)
  (:import-from :gl-editor.core.nodes
                :make-cursor-node)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer
                :buffer-lines
                :buffer-dirty-p
                :buffer-path
                :make-buffer-from-text)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-buffer
                :editor-buffers
                :editor-modal
                :editor-scroll-x
                :editor-scroll-y
                :editor-viewport
                :editor-cursor-node
                :editor-min-thumb-size
                :make-editor
                :make-editor-viewport
                :editor-max-buffer-width
                :recompute-max-buffer-width
                :editor-file-browser)
  (:import-from :gl-editor.render.editor
                :recompute-layout)
  (:export :init-editor-view))

(in-package :gl-editor.editor.editor-init)

(defun init-editor-view (editor editor-atlas ui-atlas window-width window-height)
  (let* ((menu-h   (round (glyph-atlas-line-height ui-atlas)))
         (status-h (round (glyph-atlas-line-height ui-atlas)))
         (v-thickness *scrollbar-height*)
         (h-thickness *scrollbar-width*)
         (vp (make-editor-viewport
               :x 0
               :y menu-h
               :width  (- window-width h-thickness)
               :height (- window-height menu-h status-h v-thickness))))
    (setf (editor-cursor-node editor)
          (make-cursor-node
           0
           0
           (round (glyph-atlas-char-width editor-atlas))
           (round (glyph-atlas-line-height editor-atlas))))

    (setf (editor-min-thumb-size editor) 24)

    (setf (editor-viewport editor) vp)
    (recompute-layout editor)))
