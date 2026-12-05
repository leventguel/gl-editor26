(defpackage :gl-editor.scroll.scroll-logic
  (:use :cl
	:gl-editor.core.config
        :gl-editor.core.editor.editor-state
        :gl-editor.core.buffer.buffer-core
	:gl-editor.fonts.glyph-atlas
        :gl-editor.core.state-dependents.visual-lines
        :gl-editor.core.state-dependents.editor-area-layout)
  (:import-from :gl-editor.render.render-scrollbars
                :horizontal-thumb-geometry
                :horizontal-thumb-hit-p
                :vertical-thumb-geometry
                :vertical-thumb-hit-p)
  (:import-from :gl-editor.core.state-dependents.visual-lines
		:visual-layout
		:visual-layout-default-line-height)
  (:export
   :scrollbar-start-drag
   :scrollbar-drag-update
   :scrollbar-start-drag-vertical
   :scrollbar-drag-update-vertical
   :clamp-scroll
   :scroll-wheel-update))

(in-package :gl-editor.scroll.scroll-logic)

(defun clamp-scroll (editor)
  "Clamp editor-scroll-x/y to valid editor-area scroll ranges."
  (let* ((max-x (editor-max-scroll-x editor))
         (max-y (editor-max-scroll-y editor)))
    (setf (editor-scroll-y editor)
          (min max-y (max 0 (editor-scroll-y editor))))
    (setf (editor-scroll-x editor)
          (min max-x (max 0 (editor-scroll-x editor))))
    (values max-x max-y)))

(defun scrollbar-start-drag (editor mx my editor-w status-h)
  (declare (ignore editor-w status-h my))
  (multiple-value-bind (tx tw)
      (horizontal-thumb-geometry editor)
    (setf (editor-dragging-scrollbar editor) :horizontal)
    (setf (editor-drag-offset editor) (- mx tx))))

(defun scrollbar-drag-update (editor mx editor-w)
  (declare (ignore editor-w))
  (let* ((vp            (editor-viewport editor))
         (track-w       (editor-viewport-width vp))
         (max-x         (editor-max-scroll-x editor)))
    (multiple-value-bind (thumb-x thumb-w)
        (horizontal-thumb-geometry editor)
      (declare (ignore thumb-x))
      (let* ((raw-left     (- mx (editor-drag-offset editor)))
             (clamped-left (max 0 (min raw-left (- track-w thumb-w))))
             (range        (max 1 (- track-w thumb-w)))
             (ratio        (if (> range 0) (/ clamped-left range) 1.0))
             (new-scroll-x (round (* ratio max-x))))
        (setf (editor-scroll-x editor)
              (min max-x (max 0 new-scroll-x)))))))

(defun scrollbar-start-drag-vertical (editor mx my editor-h menu-h)
  (declare (ignore editor-h menu-h mx))
  (multiple-value-bind (ty th)
      (vertical-thumb-geometry editor)
    (setf (editor-dragging-scrollbar editor) :vertical)
    (setf (editor-drag-offset editor) (- my ty))))

#+(or)
(defun scrollbar-drag-update-vertical (editor my editor-h menu-h)
  (declare (ignore editor-h menu-h))
  (let* ((vp        (editor-viewport editor))
         (track-top (editor-viewport-y vp))
         (track-h   (editor-viewport-height vp))
	 (track-h-content (* (editor-viewport-rows editor)
			     (visual-layout-default-line-height (editor-visual-lines editor))))
         (max-y     (editor-max-scroll-y editor))
         ;; current thumb geometry
         (thumb-y   (multiple-value-bind (ty th)
                        (vertical-thumb-geometry editor)
                      (declare (ignore ty))
                      th))
         ;; mouse position relative to track
         (raw-local   (- my track-top (editor-drag-offset editor)))
         ;; travel based on actual thumb height
         (travel      (max 0 (- track-h thumb-y)))
         (clamped-pos (max 0 (min raw-local travel)))
         (range       (max 1 travel))
         (ratio       (/ clamped-pos range))
         (new-scroll-y (round (* ratio max-y))))
    (setf (editor-scroll-y editor)
          (min max-y (max 0 new-scroll-y)))))

(defun scrollbar-drag-update-vertical (editor my editor-h menu-h)
  (declare (ignore editor-h menu-h))
  (let* ((vp        (editor-viewport editor))
	 (status-h  (glyph-atlas-line-height *atlas*))
         (track-top (editor-viewport-y vp))
         ;;(track-h   (- (+ track-top (editor-viewport-height vp)) status-h))
	 (track-h   (editor-viewport-height vp))
         (max-y     (editor-max-scroll-y editor)))
    (multiple-value-bind (ty th)
        (vertical-thumb-geometry editor)
      ;; mouse position relative to track
      (let* ((raw-local   (- my track-top (editor-drag-offset editor)))
             ;; travel based on actual thumb height
             (travel      (max 0 (- track-h th)))
             (clamped-pos (max 0 (min raw-local travel)))
             (range       (max 1 travel))
             (ratio       (if (> range 0) (/ clamped-pos range) 1.0))
             (new-scroll-y (round (* ratio max-y))))
	(setf (editor-scroll-y editor)
	      (max 0 (min max-y (floor new-scroll-y))))))))
;;        (setf (editor-scroll-y editor)
;;              (min max-y (max 0 new-scroll-y)))))))

(defun scroll-wheel-update (editor dx dy editor-w editor-h)
  (declare (ignore editor-w editor-h))
  ;; TEMP: disable thumb-based mapping, just adjust scroll
  (decf (editor-scroll-y editor) (round dy))
  (incf (editor-scroll-x editor) (round dx))
  (clamp-scroll editor))
