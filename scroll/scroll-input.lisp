(defpackage :gl-editor.scroll.scroll-input
  (:use :cl :gl-editor.core.config)
  (:import-from :glfw
                :get-clipboard-string
                :set-clipboard-string
                :*window*)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-scroll-x
                :editor-scroll-y
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-buffer
                :editor-selection-mode
                :editor-clipboard
                :set-editor-clipboard
                :editor-dragging-scrollbar)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-line-height)
  (:import-from :gl-editor.selection.selection-controller
                :toggle-selection-mode)
  (:import-from :gl-editor.commands.commands
                :insert-newline
                :insert-character
                :delete-backward
                :delete-forward
                :copy-selection-command
                :cut-selection-command
                :paste-command
                :paste-command-vertical
                :paste-command-vertical-parallel
                :undo-command
                :redo-command
                :transpose-command
                :rotate-command
                :column-insert-command
                :fill-rectangle-command
                :start-vertical-overlay-command
                :end-vertical-overlay-command
                :toggle-global-mode
                :toggle-visual-layout-mode-command
                :replay-last-paste)
  (:import-from :gl-editor.commands.modes
                :handle-key)
  (:import-from :gl-editor.render.editor
                :recompute-layout
                :redraw-editor
                :toggle-wrap-mode)
  (:import-from :gl-editor.render.render-scrollbars
                :horizontal-thumb-hit-p
                :vertical-thumb-hit-p
                :horizontal-thumb-geometry
                :vertical-thumb-geometry)
  (:import-from :gl-editor.scroll.scroll-logic
                :scrollbar-start-drag
                :scrollbar-start-drag-vertical
                :scrollbar-drag-update
                :scrollbar-drag-update-vertical
                :scroll-wheel-update)
  (:export :scrollbar-click-handler
           :on-cursor-pos
           :on-scroll))

(in-package :gl-editor.scroll.scroll-input)

;;; ------------------------------------------------------------
;;; mouse input (movement, selection, commands)
;;; ------------------------------------------------------------

(defun scrollbar-click-handler (editor mx my)
  (let* ((vp (editor-viewport editor)))
    (when (null vp)
      (return-from scrollbar-click-handler nil))

    (let* ((track-left (editor-viewport-x vp))
           (track-w    (editor-viewport-width vp))
           (track-top  (editor-viewport-y vp))
           (track-h    (editor-viewport-height vp)))

      ;; horizontal scrollbar
      (when (horizontal-thumb-hit-p editor mx my)
        (scrollbar-start-drag editor mx my track-w 0)
        (return-from scrollbar-click-handler t))

      ;; vertical scrollbar
      (when (vertical-thumb-hit-p editor mx my)
        (scrollbar-start-drag-vertical editor mx my track-h track-top)
        (return-from scrollbar-click-handler t))

      nil)))

(defun on-cursor-pos (window mx my)
  (let* ((editor *current-editor*)
         (vp (editor-viewport editor)))
    (when (null vp)
      (return-from on-cursor-pos nil))

    (let* ((track-left (editor-viewport-x vp))
           (track-w    (editor-viewport-width vp))
           (track-top  (editor-viewport-y vp))
           (track-h    (editor-viewport-height vp)))

      ;; horizontal drag
      (when (eq (editor-dragging-scrollbar editor) :horizontal)
        (scrollbar-drag-update editor mx track-w))
        ;;(recompute-layout editor))

      ;; vertical drag
      (when (eq (editor-dragging-scrollbar editor) :vertical)
        (scrollbar-drag-update-vertical editor my track-h track-top)
        ))))

(defun on-scroll (window dx dy)
  (let* ((editor *current-editor*)
         (vp (editor-viewport editor)))
    (when (null vp)
      (return-from on-scroll nil))

    ;; DEBUG LOG
    #+debug
    (progn
    (format t "~&SCROLL EVENT: dx=~A dy=~A~%" dx dy)
    (format t "scroll-x=~A scroll-y=~A~%"
            (editor-scroll-x editor)
            (editor-scroll-y editor))
    (format t "viewport: x=~A y=~A w=~A h=~A~%"
            (editor-viewport-x vp)
            (editor-viewport-y vp)
            (editor-viewport-width vp)
            (editor-viewport-height vp)))

    ;; continue normal logic
    (let* ((track-w (editor-viewport-width vp))
           (track-h (editor-viewport-height vp)))
      (scroll-wheel-update editor dx dy track-w track-h)
      )))
