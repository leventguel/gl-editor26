;; render/status-line.lisp
(defpackage :gl-editor.render.status-line
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config)
  (:import-from :gl-editor.core.transform
                :make-identity-transform)
  (:import-from :gl-editor.core.nodes
                :make-node)
  (:import-from :gl-editor.fonts.glyph-atlas
		:glyph-atlas
                :glyph-atlas-char-width
                :glyph-atlas-line-height
		:glyph-atlas-ascent)
  (:import-from :gl-editor.core.search.search-ui
                :search-ui-state-active
                :editor-search-state-ui-state)
  (:import-from :gl-editor.core.terminal.terminal-state
                :terminal
                :make-terminal
                :terminal-active-p
                "SETF TERMINAL-ACTIVE-P"
                :terminal-mode
                "SETF TERMINAL-MODE"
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
                "SETF TERMINAL-LINE")
  (:import-from :gl-editor.core.editor.editor-state
                :editor-selection-mode
                :editor-global-mode
                :editor-cursor-x
                :editor-cursor-y
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-wrap-mode
                :editor-status-message
                :editor-search-state
                :editor-terminal
                :set-editor-status-message)
  (:import-from :gl-editor.render.render-node
                :draw-colored-quad)
  (:import-from :gl-editor.render.render-text
                :text-width
                :render-text-node
                :render-ui-text-node)
  (:export :draw-status-line))

(in-package :gl-editor.render.status-line)

(defun wrap-text (atlas text max-width)
  "Wrap TEXT into multiple lines so that each line fits MAX-WIDTH pixels."
  (let ((words (split-sequence:split-sequence #\Space text))
        (lines '())
        (current ""))
    (dolist (w words)
      (let ((candidate (if (string= current "")
                           w
                           (concatenate 'string current " " w))))
        (if (> (text-width atlas candidate) max-width)
            (progn
              (push current lines)
              (setf current w))
            (setf current candidate))))
    (push current lines)
    (nreverse lines)))


(defun draw-status-line (editor atlas)
  (let* ((mode       (editor-selection-mode editor))
         (vmode      (if (editor-global-mode editor) "INSERT" "REPLACE"))
         (cx         (editor-cursor-x editor))
         (cy         (editor-cursor-y editor))
         (wrap-mode  (editor-wrap-mode editor))
         (msg        (editor-status-message editor))
	 (ascent     (glyph-atlas-ascent atlas))

         ;; split into logical lines
         (line1 (format nil "MODE: ~A   GLOBAL: ~A   CURSOR: (col:~D,row:~D)   WRAP-MODE: ~A"
                        mode vmode cx cy (if wrap-mode "ON" "OFF")))
         (line2 msg)

         ;; geometry
         (vp            (editor-viewport editor))
         (header-h      (round (glyph-atlas-line-height *atlas*)))
         (search-h      (round (glyph-atlas-line-height *atlas*)))
         (terminal-h    *terminal-height*)
         (status-h      (round (* 2 (glyph-atlas-line-height *atlas*))))
         (search-active (search-ui-state-active
                         (editor-search-state-ui-state
                          (editor-search-state editor))))
         (terminal-active (terminal-active-p (editor-terminal editor)))
         (search-total-h (if search-active
                             (+ header-h search-h)
                             0))
         (terminal-total-h (if terminal-active
                               terminal-h
                               0))
         (x         (editor-viewport-x vp))
         ;; we are positioning status-bar relative to the search-bar or terminal
         (y         (+ (editor-viewport-y vp)
                       (editor-viewport-height vp)
                       search-total-h))
         (w         (+ (editor-viewport-width vp) *scrollbar-width*))
         (line-h    (round (glyph-atlas-line-height atlas)))

         ;; wrap message line to fit width
         (wrapped   (wrap-text atlas line2 w))
         (msg-line1 (first wrapped))
         (msg-line2 (second wrapped))  ;; may be NIL
         (tform     (make-identity-transform)))

    ;; background
    (destructuring-bind (r g b a)
        (theme-color *default-theme* :ui-status-background)
      (draw-colored-quad x y w status-h r g b a))

    ;; line 1 (mode/global/cursor)
    (let ((node1 (make-node
                  :x x
                  :y (+ y ascent)
                  :width 0
                  :height 0
                  :children (vector line1))))
      (render-ui-text-node node1 tform atlas
                           (theme-color *default-theme* :ui-status-text)))

    ;; line 2 (wrapped message)
    (let ((node2 (make-node
                  :x x
                  :y (+ y line-h ascent)
                  :width 0
                  :height 0
                  :children (vector (or msg-line1 "")))))
      (render-ui-text-node node2 tform atlas
                           (theme-color *default-theme* :ui-status-text)))

    ;; optional third line if wrapping produced more than 1 line
    (when msg-line2
      (let ((node3 (make-node
                    :x x
                    :y (+ y (* 2 line-h) ascent)
                    :width 0
                    :height 0
                    :children (vector msg-line2))))
        ;; only draw if you increase status-h to 3 lines
        ;; (render-ui-text-node node3 tform atlas
        ;;                      (theme-color *default-theme* :ui-status-text))
        ))))
