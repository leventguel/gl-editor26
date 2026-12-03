;;; ui/file-browser.lisp
;; ready
(defpackage :gl-editor.browsers.file-browser
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.render.render-node
        :gl-editor.render.render-text
        :gl-editor.core.gl-init)
  (:import-from :gl-editor.core.editor.editor-state
		:editor-file-browser
		:editor-viewport
		:editor-viewport-x
		:editor-viewport-y
		:editor-viewport-width
		:editor-viewport-height)
(:import-from :gl-editor.fonts.glyph-atlas
	      :glyph-atlas-char-width
	      :glyph-atlas-line-height
	      :glyph-atlas-ascent)
(:import-from :gl-editor.file-actions.file-action
	      :editor-load-file)
(:export :file-browser
         :file-browser-visible
         :file-browser-directory
	 :file-browser-last-visited-directory
         :file-browser-entries
         :file-browser-selected-index
	 :file-browser-scroll-y
	 :file-browser-hover-index
         :make-file-browser
	 :directory-p
	 :double-click-p
	 :file-browser-key-handler
	 :file-browser-click-handler
	 :handle-file-browser-open
         :draw-file-browser
         :show-file-browser
         :hide-file-browser
         :update-file-browser-selection
	 :update-file-browser-scroll
	 :update-file-browser-hover))

(in-package :gl-editor.browsers.file-browser)

(defstruct file-browser
  visible
  x
  y
  width
  height
  directory
  last-visited-directory
  entries
  selected-index
  scroll-y
  hover-index
  return-path
  return-content)

(defvar *last-click-time* 0)
(defvar *double-click-threshold* 0.25)

(defun directory-p (path)
  (let ((p (probe-file path)))
    (and p
         ;; directories always end with slash in namestring
         (char= (char (namestring p) (1- (length (namestring p)))) #\/))))

(defun double-click-p ()
  (let ((now (glfw:get-time)))
    (prog1 (< (- now *last-click-time*) *double-click-threshold*)
      (setf *last-click-time* now))))

(defun scan-directory (dir)
  (let* ((raw (directory (merge-pathnames "*.*" dir))))
    (cons ".." raw)))

(defun handle-file-browser-open (editor entry)
  (let ((fb (editor-file-browser editor)))
    (unless (file-browser-visible fb)
      (setf (file-browser-visible fb) t))
    (cond
      ;; directory
      ((directory-p entry)
       (setf (file-browser-last-visited-directory fb) entry)
       (show-file-browser editor
                          :directory entry
                          :x (file-browser-x fb)
                          :y (file-browser-y fb)))
      
      ;; parent directory
      ((string= (if (pathnamep entry) (namestring entry) entry) "..")
       (let ((parent (merge-pathnames "../" (file-browser-directory fb))))
	 (setf (file-browser-last-visited-directory fb) parent)
	 (show-file-browser editor
                            :directory parent
                            :x (file-browser-x fb)
                            :y (file-browser-y fb))))

      ;; file
      (t
       (editor-load-file editor entry)
       (hide-file-browser editor)
       ))))

(defun show-file-browser (editor &key directory x y)
  (let* ((fb (editor-file-browser editor))
         (vp (editor-viewport editor))
         (atlas *atlas*)
         (char-w (glyph-atlas-char-width atlas))
         (pad-x (* 2 char-w))
         (entries (scan-directory (or
				   directory
				   (file-browser-last-visited-directory fb))))
	 ;;(entries (scan-directory (or directory (file-browser-directory fb))))
	 (longest (reduce #'max entries
			  :key (lambda (e)
				 (text-width atlas
					     (if (pathnamep e)
						 (namestring e)
						 e)))))
         (desired (+ longest (* 2 pad-x)))
         (max-width (* 0.9 (editor-viewport-width vp)))
         (w (min desired max-width))
         (h (* 0.7 (editor-viewport-height vp))))
    
    (setf (file-browser-visible fb) t
          (file-browser-directory fb) (or directory (file-browser-last-visited-directory fb))
          (file-browser-entries fb) entries
          (file-browser-selected-index fb) 0
          (file-browser-scroll-y fb) 0
          (file-browser-x fb) (editor-viewport-x vp)
          (file-browser-y fb) (editor-viewport-y vp)
          (file-browser-width fb) w
          (file-browser-height fb) h)))

(defun hide-file-browser (editor)
  (setf (file-browser-visible (editor-file-browser editor)) nil))

(defun update-file-browser-selection (editor delta)
  (let* ((fb (editor-file-browser editor))
         (count (length (file-browser-entries fb))))
    (when (> count 0)
      (let* ((old-index (file-browser-selected-index fb))
             (new-index (max 0 (min (1- count)
                                    (+ old-index delta)))))
        (setf (file-browser-selected-index fb) new-index)

        ;; auto-scroll to keep selected item visible
        (let* ((vp    (editor-viewport editor))
               (atlas *atlas*)
               (line-h (glyph-atlas-line-height atlas))
               (char-w (glyph-atlas-char-width atlas))
               (pad-x (* 2 char-w))
               (pad-top (* 1.5 line-h))
	       (pad-bottom (* 1.0 line-h))
               (title-gap (* 1.0 line-h))

               ;; same geometry as draw-file-browser
               (x (or (file-browser-x fb) 0))
               (y (or (file-browser-y fb) 0))
               (item-h line-h)
               (item-gap (* 0.3 line-h))
               (item-step (+ item-h item-gap))

               (items-start (+ y pad-top title-gap))
               (scroll-y (file-browser-scroll-y fb))

               ;; compute item position
               (item-top (+ items-start (- (* new-index item-step) scroll-y)))
               (item-bottom (+ item-top item-h))

               ;; compute visible region
               (list-h (- (or (file-browser-height fb) (* 0.7 (editor-viewport-height vp)))
                          (+ pad-top title-gap pad-bottom))))
          ;; scroll up if item is above visible region
          (when (< item-top items-start)
            (setf (file-browser-scroll-y fb)
                  (- (* new-index item-step))))

          ;; scroll down if item is below visible region
          (when (> item-bottom (+ items-start list-h))
            (setf (file-browser-scroll-y fb)
                  (- (* new-index item-step)
                     (- list-h item-h)))))))))

(defun update-file-browser-scroll (editor delta)
  (let* ((fb (editor-file-browser editor))
         (line-h (glyph-atlas-line-height *atlas*)))
    (incf (file-browser-scroll-y fb) (* delta line-h))
    (when (< (file-browser-scroll-y fb) 0)
      (setf (file-browser-scroll-y fb) 0))))

(defun update-file-browser-hover (editor x y)
  ;; ------------------------------------------------------------
  ;; 1) STOP hover when browser is not visible
  ;; ------------------------------------------------------------
  (unless (file-browser-visible (editor-file-browser editor))
    (return-from update-file-browser-hover nil))

  (let* ((fb (editor-file-browser editor))
         ;; ------------------------------------------------------------
         ;; 2) STOP hover when mouse is OUTSIDE the browser window
         ;; ------------------------------------------------------------
         (x0 (file-browser-x fb))
         (y0 (file-browser-y fb))
         (w  (file-browser-width fb))
         (h  (file-browser-height fb)))
    (unless (and (>= x x0)
                 (<= x (+ x0 w))
                 (>= y y0)
                 (<= y (+ y0 h)))
      ;; mouse is outside → clear hover and stop
      (setf (file-browser-hover-index fb) nil)
      (return-from update-file-browser-hover nil))

  ;; ------------------------------------------------------------
  ;; 3) Your existing hover logic continues unchanged below
  ;; ------------------------------------------------------------
  (let* ((entries (file-browser-entries fb))
         (line-h (glyph-atlas-line-height *atlas*))
         (item-gap (* 0.3 line-h))
         (item-step (+ line-h item-gap))
         (pad-x (* 2 (glyph-atlas-char-width *atlas*)))
         (pad-top (* 1.5 line-h))
         (pad-bottom (* 1.0 line-h))
         (title-gap (* 1.0 line-h))
         (x0 (file-browser-x fb))
         (y0 (file-browser-y fb))
         (items-start (+ y0 pad-top title-gap))
         (scroll-y (file-browser-scroll-y fb))

         (list-x (+ x0 pad-x))
         (list-y items-start)
         (list-w (- (file-browser-width fb) (* 2 pad-x)))
         (list-h (- (file-browser-height fb)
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
                  (setf (file-browser-hover-index fb) i)
                  (setf hit t))
                (when (eq i (file-browser-hover-index fb))
                  (setf (file-browser-hover-index fb) nil))))

    hit)))

(defun file-browser-key-handler (editor key)
  (case key
    (:up
     (update-file-browser-selection editor -1))
    (:down
     (update-file-browser-selection editor +1))
    (:enter
     (let* ((fb (editor-file-browser editor))
            (entries (file-browser-entries fb))
            (idx (file-browser-selected-index fb)))
       (format t "~&[FB-ENTER] idx=~A entries-len=~A~%" idx (length entries))
       (when (and idx (< idx (length entries)))
         (let ((entry (nth idx entries)))
           (format t "~&[FB-ENTER] entry=~A~%" entry)
           (handle-file-browser-open editor entry)))))
    (otherwise nil)))

(defun file-browser-click-handler (editor x y)
  (format t "~&[FB-CLICK] x=~A y=~A~%" x y)

  (let* ((fb (editor-file-browser editor))
         (entries (file-browser-entries fb))
         (count (length entries)))

    (when (file-browser-visible fb)
      ;; only handle clicks when mouse button is down
      (when (not (eq (glfw:get-mouse-button :left glfw:*window*) :press))
        (return-from file-browser-click-handler nil))

      ;; now do geometry test
      (let* ((line-h (glyph-atlas-line-height *atlas*))
             (char-w (glyph-atlas-char-width *atlas*))
             (pad-x (* 2 char-w))
             (pad-top (* 1.5 line-h))
             (title-gap (* 1.0 line-h))
             (x0 (file-browser-x fb))
             (y0 (file-browser-y fb))
             (items-start (+ y0 pad-top title-gap))
             (item-h line-h)
             (item-gap (* 0.3 line-h))
             (item-step (+ item-h item-gap))
             (scroll-y (file-browser-scroll-y fb)))

        (loop for entry in entries
              for i from 0
              for iy = (+ items-start (- (* i item-step) scroll-y))
              do
                (when (and (>= x (+ x0 pad-x))
                           (<= x (+ x0 pad-x (- (file-browser-width fb) (* 2 pad-x))))
                           (>= y iy)
                           (<= y (+ iy item-h)))
                  (setf (file-browser-selected-index fb) i)
                  (when (double-click-p)
                    (handle-file-browser-open editor entry))
                  (return-from file-browser-click-handler t))))
      nil)))

(defun draw-file-browser (editor atlas)
  (let ((fb (editor-file-browser editor)))
    (when (file-browser-visible fb)
      (let* ((vp    (editor-viewport editor))
             (vp-x  (editor-viewport-x vp))
             (vp-y  (editor-viewport-y vp))
             (vp-w  (editor-viewport-width vp))
             (vp-h  (editor-viewport-height vp))

             ;; geometry identical to menu modal
             (line-h      (glyph-atlas-line-height atlas))
             (char-w      (glyph-atlas-char-width atlas))
             (pad-x       (* 2 char-w))
             (pad-top     (* 1.5 line-h))
             (pad-bottom  (* 1.0 line-h))
             (title-gap   (* 1.0 line-h))

             ;; window size
             (w (or (file-browser-width fb)
                    (* 0.6 vp-w)))
             (h (or (file-browser-height fb)
                    (* 0.7 vp-h)))

             ;; center window if no coords given
             (x (or (file-browser-x fb)
                    (+ vp-x (/ (- vp-w w) 2))))
             (y (or (file-browser-y fb)
                    (+ vp-y (/ (- vp-h h) 2))))

             (tform (make-identity-transform))

             (title-y (+ y pad-top (glyph-atlas-ascent atlas)))

             (entries (file-browser-entries fb))
             (count   (length entries))

             (item-h  line-h)
             (item-gap (* 0.3 line-h))
             (item-step (+ item-h item-gap))

             (items-start (+ title-y title-gap))

             (scroll-y (file-browser-scroll-y fb))
	     )
	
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
                           :children (vector "Open File"))))
          (render-ui-modal-text-node title-node tform atlas
                                     (theme-color *default-theme* :ui-modal-text)))

        ;; scissor for file list
        (let* ((list-x (+ x pad-x))
               (list-y items-start)
               (list-w (- w (* 2 pad-x)))
               (list-h (- h (+ pad-top title-gap pad-bottom)))
	       (content-height (* count item-step))
	       (visible-height list-h)
	       (max-scroll (max 0 (- content-height visible-height))))

	  ;; clamp scroll
	  (setf (file-browser-scroll-y fb)
		(max 0 (min (file-browser-scroll-y fb) max-scroll)))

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
                    (let* ((selected (= i (file-browser-selected-index fb)))
                           (text-x (+ x pad-x))
                           (text-y (+ iy (/ (- item-h line-h) 2) (glyph-atlas-ascent atlas))))

		      ;; hover highlight
		      (when (eq i (file-browser-hover-index fb))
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
			 (+ iy item-h)   ;; just under the row
			 list-w
			 1               ;; 1px line
			 r g b a))

                      (let ((node (make-node
                                   :x text-x
                                   :y text-y
                                   :width 0
                                   :height 0
                                   :children (vector (if (pathnamep entry) (namestring entry) entry)))))
                        (render-ui-modal-text-node node tform atlas
                                                   (theme-color *default-theme* :ui-modal-text))))))

          (gl:disable #x0C11))))))

