(defpackage :gl-editor.ui.ui-logic
  (:use :cl)
  (:import-from :gl-editor.core.config
                :*atlas*
                :*mouse-wheel-delta*
                :*scrollbar-width*)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-modal
                :editor-input-modal
                :editor-file-browser
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-char-width
                :glyph-atlas-line-height)
  (:import-from :gl-editor.render.render-text
                :text-width)
  (:import-from :gl-editor.render.editor
                :editor-click-at
                :editor-update-cursor)
  (:import-from :gl-editor.browsers.file-browser
                :file-browser-visible
                :file-browser-x
                :file-browser-y
                :file-browser-width
                :file-browser-height
                :file-browser-directory
                :file-browser-entries
                :file-browser-selected-index
                :file-browser-scroll-y
                :file-browser-hover-index
                :file-browser-key-handler
                :file-browser-click-handler
                :update-file-browser-hover)
  (:import-from :gl-editor.ui.ui-modal
                :modal-visible
                "SETF MODAL-VISIBLE"
                :modal-title
                :modal-items
                :modal-selected-index
                "SETF MODAL-SELECTED-INDEX"
                :modal-x
                :modal-y
                :make-modal
                :input-modal
                :input-modal-visible
                :input-modal-title
                :input-modal-x
                :input-modal-y
                :input-modal-text
                :input-modal-cursor-index
                :input-modal-scroll-x
                :make-input-modal
                :draw-modal
                :show-modal
                :show-input-modal
                :hide-modal
                :hide-input-modal
                :handle-modal-selection
                #|:switch-modal-menu|#
                :init-editor-ui
                ;; NEW:
                :input-modal-insert-char
                :input-modal-backspace
                :input-modal-move-left
                :input-modal-move-right
                :input-modal-submit
                )
  (:import-from :gl-editor.ui.ui-core
                :ui-hide-all
                :ui-show-open-by-name)
  (:import-from :gl-editor.ui.ui-input
                :menu-coordinates
                :menu-click-handler
                :modal-click-handler
                :switch-modal-menu)
  (:export
   :modal-click-handler
   :mouse-wheel-event-p
   :mouse-wheel-delta
   :handle-ui-pointer-event))

(in-package :gl-editor.ui.ui-logic)

(defvar *mouse-down* t)

;; ------------------------------------------------------------
;; Geometry helpers
;; ------------------------------------------------------------

(defun inside-rect-p (x y rx ry rw rh)
  (and (>= x rx) (< x (+ rx rw))
       (>= y ry) (< y (+ ry rh))))

(defun pointer-inside-editor-p (editor x y)
  (let* ((vp (editor-viewport editor))
         (ex (editor-viewport-x vp))
         (ey (editor-viewport-y vp))
         (ew (editor-viewport-width vp))
         (eh (editor-viewport-height vp)))
    (inside-rect-p x y ex ey ew eh)))

(defun pointer-inside-menu-p (editor x y)
  (let* ((items '("FILE" "EDIT" "VIEW" "HELP"))
         (item-width 80)
         (menu-h (glyph-atlas-line-height *atlas*))
         (total-width (* item-width (length items))))
    (and (< y menu-h)
         (< x total-width))))

#+(or)
(defun pointer-inside-menu-p (editor x y)
  (let* ((menu-h (glyph-atlas-line-height *atlas*))
         (vp (editor-viewport editor))
         (w (+ (editor-viewport-width vp)
               *scrollbar-width*)))
    (and (< y menu-h)
         (< x w))))

(defun pointer-inside-modal-p (editor x y)
  (let ((m (editor-modal editor)))
    (when (modal-visible m)
      (let* ((vp (editor-viewport editor))
             (vp-x (editor-viewport-x vp))
             (vp-y (editor-viewport-y vp))
             (vp-w (editor-viewport-width vp))
             (vp-h (editor-viewport-height vp))
             (atlas *atlas*)
             (line-h (glyph-atlas-line-height atlas))
             (char-w (glyph-atlas-char-width atlas))
             (pad-x (* 2 char-w))
             (pad-top (* 1.5 line-h))
             (title-gap (* 1.0 line-h))
             (items (modal-items m))
             (longest (if items
                          (reduce #'max items
                                  :key (lambda (s)
                                         (text-width atlas s)))
                          0))
             (title-w (text-width atlas (modal-title m)))
             (content-w (max longest title-w))
             (w (min (+ content-w (* 2 pad-x))
                     (* 0.7 vp-w)))
             (h (+ pad-top title-gap
                   (* (length items)
                      (+ line-h (* 0.3 line-h))))))
        (inside-rect-p x y
                       (modal-x m)
                       (modal-y m)
                       w h)))))

#+(or)
(defun pointer-inside-modal-p (editor x y)
  (let ((m (editor-modal editor)))
    (when (modal-visible m)
      (let* ((vp (editor-viewport editor))
             (vp-x (editor-viewport-x vp))
             (vp-y (editor-viewport-y vp))
             (vp-w (editor-viewport-width vp))
             (vp-h (editor-viewport-height vp))
             (atlas *atlas*)
             (line-h (glyph-atlas-line-height atlas))
             (char-w (glyph-atlas-char-width atlas))
             (pad-x (* 2 char-w))
             (pad-top (* 1.5 line-h))
             (title-gap (* 1.0 line-h))
             (items (modal-items m))
             (longest (if items
                          (reduce #'max items
                                  :key (lambda (s)
                                         (text-width atlas s)))
                          0))
             (title-w (text-width atlas (modal-title m)))
             (content-w (max longest title-w))
             (w (min (+ content-w (* 2 pad-x))
                     (* 0.7 vp-w)))
             (h (+ pad-top title-gap
                   (* (length items)
                      (+ line-h (* 0.3 line-h))))))
        (inside-rect-p x y
                       (modal-x m)
                       (modal-y m)
                       w h)))))

#+(or)
(defun pointer-inside-modal-p (editor x y)
  (let ((m (editor-modal editor)))
    (when (modal-visible m)
      ;; approximate modal bounding box
      (let* ((atlas *atlas*)
             (line-h (glyph-atlas-line-height atlas))
             (char-w (glyph-atlas-char-width atlas))
             (pad-x (* 2 char-w))
             (pad-top (* 1.5 line-h))
             (title-gap (* 1.0 line-h))
             (items (modal-items m))
             (longest (if items
                          (reduce #'max items
                                  :key (lambda (s)
                                         (text-width atlas s)))
                          0))
             (title-w (text-width atlas (modal-title m)))
             (content-w (max longest title-w))
             (win-w (first (glfw:get-window-size glfw:*window*)))
             (win-h (second (glfw:get-window-size glfw:*window*)))
             (w (min (+ content-w (* 2 pad-x))
                     (* 0.7 win-w)))
             (h (+ pad-top title-gap
                   (* (length items)
                      (+ line-h (* 0.3 line-h))))))
        (inside-rect-p x y
                       (modal-x m)
                       (modal-y m)
                       w h)))))

;; ------------------------------------------------------------
;; Mouse wheel (unchanged)
;; ------------------------------------------------------------

(defun mouse-wheel-event-p ()
  (not (zerop *mouse-wheel-delta*)))

(defun mouse-wheel-delta ()
  (prog1 *mouse-wheel-delta*
    (setf *mouse-wheel-delta* 0)))

;; ------------------------------------------------------------
;; NEW: Unified pointer event handler
;; ------------------------------------------------------------

(defun handle-ui-pointer-event (editor type x y &optional button dx dy)
  (case type

    ;; ------------------------------------------------------------
    ;; MOVE
    ;; ------------------------------------------------------------
    (:move

     ;; menu hover
     (when (pointer-inside-menu-p editor x y)
       (let* ((items '("FILE" "EDIT" "VIEW" "HELP"))
              (item-width 80)
              (idx (floor (/ x item-width))))
         (when (and (>= idx 0) (< idx (length items)))
           (setf (file-browser-hover-index (editor-file-browser editor))
                 idx))))

     ;; file browser hover
     (let ((fb (editor-file-browser editor)))
       (when (file-browser-visible fb)
         (update-file-browser-hover editor x y))))

    ;; ------------------------------------------------------------
    ;; DOWN
    ;; ------------------------------------------------------------
    (:down
     (setf *mouse-down* t)
     (cond
       ((pointer-inside-modal-p editor x y)
        nil)

       ((pointer-inside-menu-p editor x y)
        nil)

       (t
         (unless (input-modal-visible (editor-input-modal editor))
           (ui-hide-all editor)))))

    ;; ------------------------------------------------------------
    ;; UP
    ;; ------------------------------------------------------------
    (:up
     (setf *mouse-down* nil))

    ;; ------------------------------------------------------------
    ;; CLICK
    ;; ------------------------------------------------------------
    (:click
     (cond
       ;; editor click
       ((and (pointer-inside-editor-p editor x y)
             (not (pointer-inside-modal-p editor x y))
             (not (input-modal-visible (editor-input-modal editor)))
             (not (file-browser-visible (editor-file-browser editor)))
         (editor-click-at editor x y)))

       ;; modal click
       ((pointer-inside-modal-p editor x y)
        (let ((item (modal-click-handler editor x y)))
          (when item
            (handle-modal-selection editor item))))

       ;; menu click
       ((pointer-inside-menu-p editor x y)
        (let ((item (menu-click-handler editor x y)))
          (when item
            item)))

       ;; file browser click
       ((file-browser-visible (editor-file-browser editor))
        (file-browser-click-handler editor x y))

       ;; outside everything
       (t
        (ui-hide-all editor))))))
