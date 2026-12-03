;;; browsers/buffer-browser.lisp
;; A clean buffer-switching browser with the same UI geometry
;; as file-browser, but without filesystem semantics.

(defpackage :gl-editor.browsers.buffer-browser
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.render.render-node
        :gl-editor.render.render-text
        :gl-editor.core.gl-init)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-buffer
                :editor-buffers
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
		:editor-buffer-browser)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-path)
  (:import-from :gl-editor.file-actions.file-action
                :switch-to-buffer)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-char-width
                :glyph-atlas-line-height
		:glyph-atlas-ascent)
  (:export :buffer-browser
           :buffer-browser-visible
           :buffer-browser-entries
           :buffer-browser-selected-index
           :buffer-browser-scroll-y
           :buffer-browser-hover-index
           :make-buffer-browser
	   "SETF BUFFER-BROWSER"
           :show-buffer-browser
           :hide-buffer-browser
           :update-buffer-browser-selection
           :update-buffer-browser-scroll
           :update-buffer-browser-hover
           :buffer-browser-key-handler
           :buffer-browser-click-handler
           :draw-buffer-browser))

(in-package :gl-editor.browsers.buffer-browser)

(defstruct buffer-browser
  visible
  x
  y
  width
  height
  entries
  selected-index
  scroll-y
  hover-index)

(defun show-buffer-browser (editor &key x y)
  (let* ((bb (editor-buffer-browser editor))
         (vp (editor-viewport editor))
         (atlas *atlas*)
         (char-w (glyph-atlas-char-width atlas))
         (pad-x (* 2 char-w))
         (bufs (editor-buffers editor))
         (entries (mapcar (lambda (b)
                            (let ((p (buffer-path b)))
                              (if (pathnamep p)
                                  (file-namestring p)
                                  "<unnamed>")))
                          bufs))
         (longest (reduce #'max entries
                          :key (lambda (s)
                                 (text-width atlas s))))
         (desired (+ longest (* 2 pad-x)))
         (max-width (* 0.9 (editor-viewport-width vp)))
         (w (min desired max-width))
         (h (* 0.7 (editor-viewport-height vp))))

    (setf (buffer-browser-visible bb) t
          (buffer-browser-entries bb) entries
          (buffer-browser-selected-index bb) 0
          (buffer-browser-scroll-y bb) 0
          (buffer-browser-x bb) (or x (editor-viewport-x vp))
          (buffer-browser-y bb) (or y (editor-viewport-y vp))
          (buffer-browser-width bb) w
          (buffer-browser-height bb) h)))

(defun hide-buffer-browser (editor)
  (setf (buffer-browser-visible (editor-buffer-browser editor)) nil))

(defun update-buffer-browser-selection (editor delta)
  (let* ((bb (editor-buffer-browser editor))
         (count (length (buffer-browser-entries bb))))
    (when (> count 0)
      (let* ((old-index (buffer-browser-selected-index bb))
             (new-index (max 0 (min (1- count)
                                    (+ old-index delta)))))
        (setf (buffer-browser-selected-index bb) new-index)

        ;; auto-scroll identical to file-browser
        (let* ((vp    (editor-viewport editor))
               (atlas *atlas*)
               (line-h (glyph-atlas-line-height atlas))
               (pad-x (* 2 (glyph-atlas-char-width atlas)))
               (pad-top (* 1.5 line-h))
               (pad-bottom (* 1.0 line-h))
               (title-gap (* 1.0 line-h))
               (x (or (buffer-browser-x bb) 0))
               (y (or (buffer-browser-y bb) 0))
               (item-h line-h)
               (item-gap (* 0.3 line-h))
               (item-step (+ item-h item-gap))
               (items-start (+ y pad-top title-gap))
               (scroll-y (buffer-browser-scroll-y bb))
               (item-top (+ items-start (- (* new-index item-step) scroll-y)))
               (item-bottom (+ item-top item-h))
               (list-h (- (or (buffer-browser-height bb)
                              (* 0.7 (editor-viewport-height vp)))
                          (+ pad-top title-gap pad-bottom))))

          (when (< item-top items-start)
            (setf (buffer-browser-scroll-y bb)
                  (- (* new-index item-step))))

          (when (> item-bottom (+ items-start list-h))
            (setf (buffer-browser-scroll-y bb)
                  (- (* new-index item-step)
                     (- list-h item-h)))))))))

(defun update-buffer-browser-scroll (editor delta)
  (let* ((bb (editor-buffer-browser editor))
         (line-h (glyph-atlas-line-height *atlas*)))
    (incf (buffer-browser-scroll-y bb) (* delta line-h))
    (when (< (buffer-browser-scroll-y bb) 0)
      (setf (buffer-browser-scroll-y bb) 0))))

(defun update-buffer-browser-hover (editor x y)
  (let* ((bb (editor-buffer-browser editor)))
    (unless (buffer-browser-visible bb)
      (return-from update-buffer-browser-hover nil))

    (let* ((x0 (buffer-browser-x bb))
           (y0 (buffer-browser-y bb))
           (w  (buffer-browser-width bb))
           (h  (buffer-browser-height bb)))
      (unless (and (>= x x0)
                   (<= x (+ x0 w))
                   (>= y y0)
                   (<= y (+ y0 h)))
        (setf (buffer-browser-hover-index bb) nil)
        (return-from update-buffer-browser-hover nil)))

    ;; identical hover logic to file-browser
    (let* ((entries (buffer-browser-entries bb))
           (line-h (glyph-atlas-line-height *atlas*))
           (item-gap (* 0.3 line-h))
           (item-step (+ line-h item-gap))
           (pad-x (* 2 (glyph-atlas-char-width *atlas*)))
           (pad-top (* 1.5 line-h))
           (pad-bottom (* 1.0 line-h))
           (title-gap (* 1.0 line-h))
           (x0 (buffer-browser-x bb))
           (y0 (buffer-browser-y bb))
           (items-start (+ y0 pad-top title-gap))
           (scroll-y (buffer-browser-scroll-y bb))
           (list-x (+ x0 pad-x))
           (list-y items-start)
           (list-w (- (buffer-browser-width bb) (* 2 pad-x)))
           (list-h (- (buffer-browser-height bb)
                      (+ pad-top title-gap pad-bottom)))
           (hit nil))

      (loop for i from 0 below (length entries)
            for iy = (+ items-start (- (* i item-step) scroll-y))
            do
              (if (and (>= iy list-y)
                       (<= iy (+ list-y list-h))
                       (>= x list-x)
                       (<= x (+ list-x list-w))
                       (>= y iy)
                       (<= y (+ iy line-h)))
                  (progn
                    (setf (buffer-browser-hover-index bb) i)
                    (setf hit t))
                  (when (eq i (buffer-browser-hover-index bb))
                    (setf (buffer-browser-hover-index bb) nil))))

      hit)))

(defun buffer-browser-key-handler (editor key)
  (case key
    (:up
     (update-buffer-browser-selection editor -1))
    (:down
     (update-buffer-browser-selection editor +1))
    (:enter
     (let* ((bb (editor-buffer-browser editor))
            (idx (buffer-browser-selected-index bb))
            (bufs (editor-buffers editor)))
       (when (and idx (< idx (length bufs)))
         (switch-to-buffer editor (nth idx bufs))
         (hide-buffer-browser editor))))
    (otherwise nil)))

(defun buffer-browser-click-handler (editor x y)
  (let* ((bb (editor-buffer-browser editor))
         (entries (buffer-browser-entries bb))
         (count (length entries)))

    (when (buffer-browser-visible bb)
      (when (not (eq (glfw:get-mouse-button :left glfw:*window*) :press))
        (return-from buffer-browser-click-handler nil))

      (let* ((line-h (glyph-atlas-line-height *atlas*))
             (char-w (glyph-atlas-char-width *atlas*))
             (pad-x (* 2 char-w))
             (pad-top (* 1.5 line-h))
             (title-gap (* 1.0 line-h))
             (x0 (buffer-browser-x bb))
             (y0 (buffer-browser-y bb))
             (items-start (+ y0 pad-top title-gap))
             (item-h line-h)
             (item-gap (* 0.3 line-h))
             (item-step (+ item-h item-gap))
             (scroll-y (buffer-browser-scroll-y bb)))

        (loop for i from 0 below count
              for iy = (+ items-start (- (* i item-step) scroll-y))
              do
                (when (and (>= x (+ x0 pad-x))
                           (<= x (+ x0 pad-x (- (buffer-browser-width bb) (* 2 pad-x))))
                           (>= y iy)
                           (<= y (+ iy item-h)))
                  (setf (buffer-browser-selected-index bb) i)
                  (switch-to-buffer editor (nth i (editor-buffers editor)))
                  (hide-buffer-browser editor)
                  (return-from buffer-browser-click-handler t))))
      nil)))

(defun draw-buffer-browser (editor atlas)
  (let ((bb (editor-buffer-browser editor)))
    (when (buffer-browser-visible bb)
      (let* ((vp    (editor-viewport editor))
             (vp-x  (editor-viewport-x vp))
             (vp-y  (editor-viewport-y vp))
             (vp-w  (editor-viewport-width vp))
             (vp-h  (editor-viewport-height vp))

             (line-h      (glyph-atlas-line-height atlas))
             (char-w      (glyph-atlas-char-width atlas))
             (pad-x       (* 2 char-w))
             (pad-top     (* 1.5 line-h))
             (pad-bottom  (* 1.0 line-h))
             (title-gap   (* 1.0 line-h))

             (w (or (buffer-browser-width bb)
                    (* 0.6 vp-w)))
             (h (or (buffer-browser-height bb)
                    (* 0.7 vp-h)))

             (x (or (buffer-browser-x bb)
                    (+ vp-x (/ (- vp-w w) 2))))
             (y (or (buffer-browser-y bb)
                    (+ vp-y (/ (- vp-h h) 2))))

             (tform (make-identity-transform))

             (title-y (+ y pad-top (glyph-atlas-ascent atlas)))

             (entries (buffer-browser-entries bb))
             (count   (length entries))

             (item-h  line-h)
             (item-gap (* 0.3 line-h))
             (item-step (+ item-h item-gap))

             (items-start (+ title-y title-gap))

             (scroll-y (buffer-browser-scroll-y bb)))

        ;; background
        (destructuring-bind (r g b a)
            (theme-color *default-theme* :ui-modal-background)
          (draw-colored-quad x y w h r g b a))

        ;; title
        (let ((title-node (make-node
                           :x (+ x pad-x)
                           :y title-y
                           :width 0
                           :height 0
                           :children (vector "Switch Buffer"))))
          (render-ui-modal-text-node title-node tform atlas
                                     (theme-color *default-theme* :ui-modal-text)))

        ;; scissor region
        (let* ((list-x (+ x pad-x))
               (list-y items-start)
               (list-w (- w (* 2 pad-x)))
               (list-h (- h (+ pad-top title-gap pad-bottom)))
               (content-height (* count item-step))
               (visible-height list-h)
               (max-scroll (max 0 (- content-height visible-height))))

          (setf (buffer-browser-scroll-y bb)
                (max 0 (min (buffer-browser-scroll-y bb) max-scroll)))

          (gl:enable #x0C11)
          (gl:scissor
           (truncate list-x)
           (truncate (- *window-height* (+ list-y list-h)))
           (truncate list-w)
           (truncate list-h))

          ;; draw entries
          (loop for entry in entries
                for i from 0
                for iy = (+ items-start (- (* i item-step) scroll-y))
                do
                (when (and (>= iy items-start)
                           (<= iy (+ list-y list-h)))
                  (let* ((selected (eq i (buffer-browser-selected-index bb)))
                         (hovered  (eq i (buffer-browser-hover-index bb)))
                         (text-x (+ x pad-x))
                         (text-y (+ iy (/ (- item-h line-h) 2) (glyph-atlas-ascent atlas))))

                    ;; hover highlight
                    (when hovered
                      (destructuring-bind (r g b a)
                          (theme-color *default-theme* :ui-modal-hover)
                        (draw-colored-quad text-x iy list-w item-h r g b a)))

                    ;; selection highlight
                    (when selected
                      (destructuring-bind (r g b a)
                          (theme-color *default-theme* :ui-modal-selection)
                        (draw-colored-quad text-x iy list-w item-h r g b a)))

                    ;; separator line
                    (destructuring-bind (r g b a)
                        (theme-color *default-theme* :ui-modal-separator)
                      (draw-colored-quad
                       text-x
                       (+ iy item-h)
                       list-w
                       1
                       r g b a))

                    ;; text
                    (let ((node (make-node
                                 :x text-x
                                 :y text-y
                                 :width 0
                                 :height 0
                                 :children (vector entry))))
                      (render-ui-modal-text-node node tform atlas
                                                 (theme-color *default-theme* :ui-modal-text))))))

          (gl:disable #x0C11))))))
