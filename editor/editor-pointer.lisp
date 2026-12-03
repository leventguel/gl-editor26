(defpackage :gl-editor.editor.editor-pointer
  (:use :cl :gl-editor.core.config)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-file-browser)
  (:import-from :gl-editor.render.editor
                :editor-click-at
                :editor-update-cursor
                #|:editor-scroll|#)
  (:import-from :gl-editor.browsers.file-browser
                :file-browser-visible
                :file-browser-click-handler)
  (:import-from :gl-editor.ui.ui-core
                :ui-hide-all)
  (:import-from :gl-editor.ui.ui-logic
                :pointer-inside-menu-p
                :pointer-inside-modal-p
                :menu-click-handler
                :modal-click-handler
                :handle-modal-selection)
  (:export :handle-editor-pointer-event))

(in-package :gl-editor.editor.editor-pointer)

(defvar *editor-mouse-down* t)

;; ------------------------------------------------------------
;; Geometry helper (same as UI version)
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

;; ------------------------------------------------------------
;; Editor‑side pointer handler
;; ------------------------------------------------------------
(defun handle-editor-pointer-event (editor type x y &optional button dx dy)
  (case type

    ;; ------------------------------------------------------------
    ;; MOVE
    ;; ------------------------------------------------------------
    (:move
       ;; dragging selection or cursor
       (when (pointer-inside-editor-p editor x y)
         (editor-update-cursor editor x y)))

    ;; ------------------------------------------------------------
    ;; DOWN
    ;; ------------------------------------------------------------
    (:down
     (setf *editor-mouse-down* t)
     (when (pointer-inside-editor-p editor x y)
       (editor-update-cursor editor x y)))

    ;; ------------------------------------------------------------
    ;; UP
    ;; ------------------------------------------------------------
    (:up
     (setf *editor-mouse-down* nil))

    ;; ------------------------------------------------------------
    ;; CLICK
    ;; ------------------------------------------------------------
    (:click
     (cond
       ;; editor click
       ((and (pointer-inside-editor-p editor x y)
             (not (pointer-inside-modal-p editor x y))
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

       (t (editor-click-at editor x y))))

    ;; ------------------------------------------------------------
    ;; SCROLL
    ;; ------------------------------------------------------------
    #|
    (:scroll
     (editor-scroll editor *mouse-wheel-delta*))
    |#
    (t (ui-hide-all editor))
    ))
