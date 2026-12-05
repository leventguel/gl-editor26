(defpackage :gl-editor.render.render-scrollbars
  (:use :cl
        :gl-editor.core.config
        :gl-editor.fonts.glyph-atlas
        :gl-editor.core.editor.editor-state
        :gl-editor.core.state-dependents.visual-lines
        :gl-editor.core.state-dependents.editor-area-layout
        )
  (:import-from :gl-editor.core.search.search-ui
                :search-ui-state-active
                :editor-search-state-ui-state)
  (:import-from :gl-editor.render.render-node
                :draw-colored-quad)
  (:export
   :horizontal-thumb-geometry
   :horizontal-thumb-hit-p
   :vertical-thumb-geometry
   :vertical-thumb-hit-p
   :render-scrollbars))

(in-package :gl-editor.render.render-scrollbars)

(defun horizontal-thumb-geometry (editor)
  (let* ((vp        (editor-viewport editor))
         (track-w   (editor-viewport-width vp))
         (ratio     (editor-thumb-ratio-x editor))
         (thumb-w   (* track-w ratio))
         (max-x     (editor-max-scroll-x editor))
         (scroll-x  (min max-x (max 0 (editor-scroll-x editor))))
         (travel    (max 0 (- track-w thumb-w)))
         (thumb-x   (if (> max-x 0)
                        (* travel (/ scroll-x max-x))
                        0))
         (min-w     (editor-min-thumb-size editor))
         (w         (max min-w thumb-w))
         (x         (min thumb-x (- track-w w))))
    (values x w)))

(defun horizontal-thumb-hit-p (editor mx my)
  (let* ((vp         (editor-viewport editor))
         (track-left (editor-viewport-x vp))
         (track-w    (editor-viewport-width vp))
         (h-thickness *scrollbar-width*)
         (line-h     (round (glyph-atlas-line-height *atlas*)))
         (status-h   (round (* 2 (glyph-atlas-line-height *atlas*))))
         ;; horizontal bar directly at bottom of editor viewport
         (y (+ (editor-viewport-y vp)
               (editor-viewport-height vp) status-h)))
    (multiple-value-bind (tx tw)
        (horizontal-thumb-geometry editor)
      (and (>= my y)
           (<  my (+ y h-thickness))
           (>= mx (+ track-left tx))
           (<  mx (+ track-left tx tw))))))

(defun vertical-thumb-geometry (editor)
  (let* ((vp         (editor-viewport editor))
         (layout     (editor-visual-lines editor))
         (line-h     (visual-layout-default-line-height layout))
         ;;(line-h      (round (glyph-atlas-line-height *atlas*)))
         (menu-h      (round (glyph-atlas-line-height *atlas*)))
         (search-h    (round (glyph-atlas-line-height *atlas*)))
         (status-h    (round (* 2 (glyph-atlas-line-height *atlas*))))
         (total-rows  (visual-layout-total-rows layout))
         (vp-rows     (floor (editor-viewport-height vp) line-h))
         (max-y       (max 0 (- total-rows vp-rows)))
         (scroll-y    (min max-y (max 0 (editor-scroll-y editor))))

         (track-top   (editor-viewport-y vp))
         (search-active (search-ui-state-active
                         (editor-search-state-ui-state
                          (editor-search-state editor))))
         ;; track height in content-space
         ;;(track-h     (* vp-rows line-h))
         (track-h    (if search-active (- (editor-viewport-height vp) 2) (editor-viewport-height vp)))

         ;; thumb height in content-space
         (thumb-h     (* track-h (/ vp-rows total-rows)))

         ;; travel distance in content-space
         (travel      (max 0 (- track-h thumb-h)))

         ;; thumb position in content-space
         (thumb-y     (if (> max-y 0)
                          (* travel (/ scroll-y max-y))
                          0))

         ;; convert to window-space
         (y           (+ track-top thumb-y))
         (h           thumb-h))
    (values y h)))

(defun vertical-thumb-hit-p (editor mx my)
  (multiple-value-bind (ty th)
      (vertical-thumb-geometry editor)
    (let* ((vp         (editor-viewport editor))
           (track-left (editor-viewport-x vp))
           (track-w    (editor-viewport-width vp))
           (v-thickness *scrollbar-height*)
           (x          (+ track-left track-w)))
      (and (>= mx x)
           (<  mx (+ x v-thickness))
           (>= my ty)
           (<  my (+ ty th))))))

(defun render-scrollbars (editor)
  (let* ((vp         (editor-viewport editor))
         (layout     (editor-visual-lines editor))
         (line-h     (visual-layout-default-line-height layout))
         (v-thickness *scrollbar-height*)
         (h-thickness *scrollbar-width*)
         (track-left (editor-viewport-x vp))
         (menu-h     (round (glyph-atlas-line-height *atlas*)))
         (header-h   (round (glyph-atlas-line-height *atlas*)))
         (search-h   (round (glyph-atlas-line-height *atlas*)))
         (search-active (search-ui-state-active
                         (editor-search-state-ui-state
                          (editor-search-state editor))))
         (search-total-h (if search-active
                           (+ header-h search-h)
                           0))
         (status-h   (round (* 2 (glyph-atlas-line-height *atlas*))))
         (track-top  (editor-viewport-y vp))
         (track-h    (if search-active (- (editor-viewport-height vp) 0) (editor-viewport-height vp)))
         (track-w    (editor-viewport-width vp))
         ;; horizontal bar directly at bottom of editor viewport
         (h-y  (+ track-top track-h search-total-h status-h))) ;; scrollbars are rendered relative to status-bar

    ;; vertical at editor right
    (multiple-value-bind (thumb-y thumb-h)
        (vertical-thumb-geometry editor)
      (let ((x (+ track-left track-w)))
        (draw-colored-quad
         x
         track-top
         v-thickness
         track-h
         (nth 0 *scrollbar-track-color*)
         (nth 1 *scrollbar-track-color*)
         (nth 2 *scrollbar-track-color*)
         (nth 3 *scrollbar-track-color*))

        (draw-colored-quad
         x
         thumb-y
         v-thickness
         thumb-h
         (nth 0 *scrollbar-thumb-color*)
         (nth 1 *scrollbar-thumb-color*)
         (nth 2 *scrollbar-thumb-color*)
         (nth 3 *scrollbar-thumb-color*))))

    ;; horizontal directly under editor viewport
    (multiple-value-bind (thumb-x thumb-w)
        (horizontal-thumb-geometry editor)
      (draw-colored-quad
       track-left
       h-y
       track-w
       h-thickness
       (nth 0 *scrollbar-track-color*)
       (nth 1 *scrollbar-track-color*)
       (nth 2 *scrollbar-track-color*)
       (nth 3 *scrollbar-track-color*))

      (draw-colored-quad
       (+ track-left thumb-x)
       h-y
       thumb-w
       h-thickness
       (nth 0 *scrollbar-thumb-color*)
       (nth 1 *scrollbar-thumb-color*)
       (nth 2 *scrollbar-thumb-color*)
       (nth 3 *scrollbar-thumb-color*)))))
