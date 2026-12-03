;;; ui/modal.lisp
(defpackage :gl-editor.ui.ui-modal
  (:use :cl :glfw
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.core.gl-init)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-line-height
                :glyph-atlas-char-width
                :glyph-atlas-ascent
                :glyph-atlas-descent)
  (:import-from :gl :enable :disable :scissor)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-path)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-modal
                :editor-input-modal
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-buffers
                :editor-buffer-browser
                :editor-file-browser
                :editor-search-modal
                :editor-search-modal-text
                :editor-search-modal-cursor)
  (:import-from :gl-editor.render.render-node
                :draw-colored-quad
                :render-text-node)
  (:import-from :gl-editor.render.render-text
                :render-ui-modal-text-node
                :text-width)
  (:import-from :gl-editor.file-actions.file-action
                :save-file-action
                :load-file-action
                :close-current-buffer
                :switch-to-buffer
                :switch-to-buffer-by-path)
  (:import-from :gl-editor.browsers.buffer-browser
                :buffer-browser
                :buffer-browser-visible
                :buffer-browser-entries
                :buffer-browser-selected-index
                :buffer-browser-scroll-y
                :buffer-browser-hover-index
                "SETF BUFFER-BROWSER"
                :make-buffer-browser
                :show-buffer-browser
                :hide-buffer-browser
                :update-buffer-browser-selection
                :update-buffer-browser-scroll
                :update-buffer-browser-hover
                :buffer-browser-key-handler
                :buffer-browser-click-handler
                :draw-buffer-browser)
  (:import-from :gl-editor.browsers.file-browser
                :file-browser-visible
                :file-browser-entries
                :file-browser-hover-index
                :file-browser-directory
                :file-browser-last-visited-directory
                :show-file-browser
                :hide-file-browser
                :make-file-browser
                :draw-file-browser
                :update-file-browser-hover)
  (:import-from :gl-editor.model.editor-model
                :make-editor-model)
  (:export :modal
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
           :draw-modal))

(in-package :gl-editor.ui.ui-modal)

(defstruct modal
  visible
  title
  items
  selected-index
  x
  y
  )

(defstruct input-modal
  visible
  title
  x
  y
  text
  cursor-index
  scroll-x)

(defun init-editor-ui (editor)
  (setf (editor-modal editor)
        (make-modal
         :visible nil
         :title ""
         :items nil
         :selected-index 0
         :x nil
         :y nil))

  (setf (editor-input-modal editor)
        (make-input-modal
         :visible nil
         :title ""
         :x nil
         :y nil
         :text ""
         :cursor-index 0
         :scroll-x 0))

  (setf (editor-buffer-browser editor)
        (make-buffer-browser
         :visible nil
         :x nil
         :y nil
         :width nil
         :height nil
         :entries nil
         :selected-index 0
         :scroll-y 0
         :hover-index 0))

  (setf (editor-file-browser editor)
      (make-file-browser
        :visible nil
        :directory *default-dir*
        :last-visited-directory *default-dir*
        :entries nil
        :selected-index 0
        :scroll-y 0
        :width 1200
        :height 600
        :hover-index 0)))

(defun show-modal (editor title items &key x y)
  (hide-input-modal editor)
  (let* ((m (editor-modal editor))
         (vp (editor-viewport editor))
         (vp-x (editor-viewport-x vp))
         (vp-y (editor-viewport-y vp))
         (vp-w (editor-viewport-width vp))
         (vp-h (editor-viewport-height vp)))
    (setf (modal-visible m) t
          (modal-title m) title
          (modal-items m) items
          (modal-selected-index m) 0
          (modal-x m) (or x (+ vp-x (/ vp-w 2)))
          (modal-y m) (or y (+ vp-y (/ vp-h 2))))))

(defun show-input-modal (editor title &key x y)
  (hide-modal editor)         ;; <-- ADD THIS
  (let ((im (editor-input-modal editor)))
    (setf (input-modal-visible im) t
          (input-modal-title im) title
          (input-modal-x im) x
          (input-modal-y im) y
          (input-modal-text im) ""
          (input-modal-cursor-index im) 0
          (input-modal-scroll-x im) 0)))

(defun hide-modal (editor)
  (setf (modal-visible (editor-modal editor)) nil))

(defun hide-input-modal (editor)
  (setf (input-modal-visible (editor-input-modal editor)) nil))

(defun handle-modal-selection (editor item)
  (format t "~&[MODAL-SELECT] item=~A~%" item)

  (let* ((m  (editor-modal editor))
         (im (editor-input-modal editor)))
    (cond
      ;; ------------------------------------------------------------
      ;; 1. Filename input modal: user pressed Enter
      ;; ------------------------------------------------------------
      ((and (input-modal-visible im)
            (stringp item))
       (hide-modal editor)
       (let ((filename item))
         (case (input-modal-title im)
           ("Open File"
            (load-file-action editor filename))
           ("Save As"
            (save-file-action editor filename))
           (t
            (format t "Unknown input modal action: ~A~%" (input-modal-title im)))))
       ;; DO NOT hide modal here
       ;; close input modal
       (setf (input-modal-visible im) nil)
       (return-from handle-modal-selection t)
       )

      ;; ------------------------------------------------------------
      ;; 2. Menu modal: Open…
      ;; ------------------------------------------------------------
      ((string= item "Open…")
       (hide-modal editor)
       (let* ((fb (editor-file-browser editor))
              (last-visited (file-browser-last-visited-directory fb)))
         (show-file-browser editor  :x (modal-x m) :y (modal-y m) :directory last-visited))
       ;;(show-file-browser editor  :x (modal-x m) :y (modal-y m))
       (return-from handle-modal-selection t))

      ;; ------------------------------------------------------------
      ;; 3. Menu modal: Open by name…
      ;; ------------------------------------------------------------
      ((string= item "Open by name…")
       (hide-modal editor)
       (show-input-modal editor "Open File" :x (modal-x m) :y (modal-y m))
       (return-from handle-modal-selection t))

      ;; ------------------------------------------------------------
      ;; 4. Menu modal: Save…
      ;; ------------------------------------------------------------
      ((string= item "Save…")
       (save-file-action editor)
       (return-from handle-modal-selection t))

      ;; ------------------------------------------------------------
      ;; 5. Menu modal: Save As…
      ;; ------------------------------------------------------------
      ((string= item "Save As…")
       (hide-modal editor)
       (show-input-modal editor "Save As" :x (modal-x m) :y (modal-y m))
       (return-from handle-modal-selection t))

      ;; ------------------------------------------------------------
      ;; 6. Menu modal: Switch Buffer
      ;; ------------------------------------------------------------
      ((string= item "Switch Buffer…")
       (hide-modal editor)
       (show-buffer-browser editor :x (modal-x m) :y (modal-y m))
       (return-from handle-modal-selection t))

      ;; ------------------------------------------------------------
      ;; 7. Menu modal: Close
      ;; ------------------------------------------------------------
      ((string= item "Close")
       (close-current-buffer editor)
       (return-from handle-modal-selection t))


      ;; ------------------------------------------------------------
      ;; 8. Menu modal: Quit
      ;; ------------------------------------------------------------
      ((string= item "Quit")
       (glfw:set-window-should-close glfw:*window* t)
       (hide-modal editor)
       (return-from handle-modal-selection t)))))

;;; ------------------------------------------------------------
;;; Input Modal Editing Functions
;;; ------------------------------------------------------------

(defun input-modal-insert-char (editor codepoint)
  (let* ((im (editor-input-modal editor))
         (text (input-modal-text im))
         (idx (input-modal-cursor-index im)))
    ;; Insert character at cursor position
    (setf (input-modal-text im)
          (concatenate 'string
                       (subseq text 0 idx)
                       (string codepoint)
                       (subseq text idx)))
    ;; Move cursor forward
    (incf (input-modal-cursor-index im))))

(defun input-modal-backspace (editor)
  (let* ((im (editor-input-modal editor))
         (text (input-modal-text im))
         (idx (input-modal-cursor-index im)))
    (when (> idx 0)
      ;; Remove character before cursor
      (setf (input-modal-text im)
            (concatenate 'string
                         (subseq text 0 (1- idx))
                         (subseq text idx)))
      ;; Move cursor backward
      (decf (input-modal-cursor-index im)))))

(defun input-modal-move-left (editor)
  (let ((im (editor-input-modal editor)))
    (when (> (input-modal-cursor-index im) 0)
      (decf (input-modal-cursor-index im)))))

(defun input-modal-move-right (editor)
  (let* ((im (editor-input-modal editor))
         (len (length (input-modal-text im))))
    (when (< (input-modal-cursor-index im) len)
      (incf (input-modal-cursor-index im)))))

(defun input-modal-submit (editor)
  "Submit the input modal text as if ENTER was pressed."
  (let* ((im (editor-input-modal editor))
         (text (input-modal-text im)))
    ;; Reuse modal selection logic
    (handle-modal-selection editor text)))


;; Modal rendering

(defun draw-modal (editor atlas)
  (let ((m  (editor-modal editor))
        (im (editor-input-modal editor))
        (bb (editor-buffer-browser editor))
        (fb (editor-file-browser editor)))
    (when (modal-visible m)
      (draw-menu-modal editor atlas))
    (when (input-modal-visible im)
      (draw-input-modal editor atlas))
    (when (buffer-browser-visible bb)
      (draw-buffer-browser editor atlas))
    (when (file-browser-visible fb)
      (draw-file-browser editor atlas))
    (when (editor-search-modal editor)
      (draw-search-modal editor atlas))))

(defun draw-menu-modal (editor atlas)
  (let ((m (editor-modal editor)))
    (hide-input-modal editor)
    (when (modal-visible m)
      (let* ((vp          (editor-viewport editor))
             (vp-x        (editor-viewport-x vp))
             (vp-y        (editor-viewport-y vp))
             (vp-w        (editor-viewport-width vp))
             (vp-h        (editor-viewport-height vp))

             (line-h      (glyph-atlas-line-height atlas))
             (char-w      (glyph-atlas-char-width atlas))

             ;; padding
             (pad-x       (* 2 char-w))
             (pad-top     (* 1.5 line-h))
             (pad-bottom  (* 1.0 line-h))
             (title-gap   (* 1.0 line-h))

             ;; dynamic width
             (items       (modal-items m))
             (longest (if items
                          (reduce #'max items
                                  :key (lambda (s)
                                         (text-width atlas s)))
                          0))
             (title-w     (text-width atlas (modal-title m)))
             (content-w   (max longest title-w))
             (w           (min (+ content-w (* 2 pad-x))
                               (* 0.7 vp-w)))

             ;; item box height and spacing (pure line-height based)
             (item-h      (* 1.0 line-h))      ; exactly as tall as text
             (item-gap    (* 0.3 line-h))
             (item-step   (+ item-h item-gap))

             ;; dynamic height
             (item-count  (length items))
             (content-h   (+ pad-top
                             title-gap
                             (* item-count item-step)
                             pad-bottom))
             (h           (min content-h (* 0.8 vp-h)))

             ;; center modal
             (x           (or (modal-x m)
                              (+ vp-x (/ (- vp-w w) 2))))
             (y           (or (modal-y m)
                              (+ vp-y (/ (- vp-h h) 2))))

             (tform       (make-identity-transform))

             ;; title position
             (title-y     (+ y pad-top (glyph-atlas-ascent atlas)))

             ;; items start
             (items-start (+ title-y title-gap)))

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
                           :children (vector (modal-title m)))))
          (render-ui-modal-text-node title-node tform atlas (theme-color *default-theme* :ui-modal-text)))

        ;; items
        (loop for item in items
              for i from 0
              do
              (let* ((iy (+ items-start (* i item-step)))
                     (text-w (text-width atlas item))
                     (text-x (+ x pad-x))
                     ;; center text vertically in item box
                     (text-y (+ iy (/ (- item-h line-h) 2) (glyph-atlas-ascent atlas)))
                     (selected (= i (modal-selected-index m))))

                ;; highlight exactly over item box
                (when selected
                  (destructuring-bind (r g b a)
                      (theme-color *default-theme* :ui-modal-selection)
                    (draw-colored-quad text-x iy (+ text-w (* 0.5 pad-x)) item-h r g b a)))

                ;; item text
                (let ((node (make-node
                             :x text-x
                             :y text-y
                             :width 0
                             :height 0
                             :children (vector item))))

                  (render-ui-modal-text-node node tform atlas (theme-color *default-theme* :ui-modal-text)))))))))

(defun draw-input-modal (editor atlas)
  (let ((im (editor-input-modal editor)))
    ;; truncate text
    ;; logical width of the input field is 20 chars only
    ;; even when the visual input field is longer it will stop at 20 chars input
    (let ((max-chars 20))
      (when (> (length (input-modal-text im)) max-chars)
        (setf (input-modal-text im)
              (subseq (input-modal-text im) 0 max-chars))
        (when (> (input-modal-cursor-index im) max-chars)
          (setf (input-modal-cursor-index im) max-chars))))

    (when (input-modal-visible im)
      (let* ((vp    (editor-viewport editor))
             (vp-x  (editor-viewport-x vp))
             (vp-y  (editor-viewport-y vp))
             (vp-w  (editor-viewport-width vp))
             (vp-h  (editor-viewport-height vp))

             ;; same geometry model as menu modal
             (line-h      (glyph-atlas-line-height atlas))
             (char-w      (glyph-atlas-char-width atlas))
             (pad-x       (* 2 char-w))
             (pad-top     (* 1.5 line-h))
             (pad-bottom  (* 1.0 line-h))
             (title-gap   (* 1.0 line-h))

             ;; fixed width like menu modal
             ;; visual width of the input field is
             (w (* 30 char-w))

             ;; height exactly like menu modal: title + gap + one line + bottom
             (h (+ pad-top title-gap line-h pad-bottom))

             ;; center modal exactly like menu modal
             (x (or (input-modal-x im)
                    (+ vp-x (/ (- vp-w w) 2))))
             (y (or (input-modal-y im)
                    (+ vp-y (/ (- vp-h h) 2))))

             (tform (make-identity-transform))

             ;; title position exactly like menu modal
             (title-y (+ y pad-top)))

        ;; background
        (destructuring-bind (r g b a)
            (theme-color *default-theme* :ui-modal-background)
          (draw-colored-quad x y (+ w (* 2 pad-x)) h r g b a))

        ;; title node exactly like menu modal
        (let ((title-node (make-node
                           :x (+ x pad-x)
                           :y title-y
                           :width 0
                           :height 0
                           :children (vector (input-modal-title im)))))
          (render-ui-modal-text-node title-node tform atlas
                                     (theme-color *default-theme* :ui-modal-text)))

        ;; input box geometry exactly like menu modal
        (let* ((bx (+ x pad-x))
               (by (+ title-y title-gap))
               (bw w)
               (bh line-h))

          ;; background of the input field
          (destructuring-bind (r g b a)
              (theme-color *default-theme* :ui-modal-input-background)
            (draw-colored-quad bx by bw bh r g b a))

          ;; border
          (destructuring-bind (r g b a)
              (theme-color *default-theme* :ui-modal-selection)
            (draw-colored-quad bx by bw 2 r g b a)
            (draw-colored-quad bx (+ by bh -2) bw 2 r g b a)
            (draw-colored-quad bx by 2 bh r g b a)
            (draw-colored-quad (+ bx bw -2) by 2 bh r g b a))

          ;; horizontal scrolling (corrected)
          (let* ((text (input-modal-text im))
                 (cursor-index (input-modal-cursor-index im))
                 (cursor-px (text-width atlas (subseq text 0 (min cursor-index (length text)))))
                 (visible-w (- bw 8))
                 (scroll-x (input-modal-scroll-x im)))

            (when (> cursor-px (+ scroll-x visible-w))
              (setf (input-modal-scroll-x im)
                    (- cursor-px visible-w)))

            (when (< cursor-px scroll-x)
              (setf (input-modal-scroll-x im)
                    cursor-px)))

          ;; cursor baseline exactly like menu modal
          (let* ((cursor-y (+ by (/ (- bh line-h) 2)))
                 (cursor-x (+ bx
                              (- (text-width atlas
                                             (subseq (input-modal-text im)
                                                     0
                                                     (input-modal-cursor-index im)))
                                 (input-modal-scroll-x im)))))
            (draw-colored-quad cursor-x cursor-y 2 line-h 1 1 1 1))

          ;; scissoring aligned to bx/by/bw/bh
          (gl:enable #x0C11)
          (gl:scissor
           (truncate bx)
           (truncate (- *window-height* (+ by bh)))
           (truncate bw)
           (truncate bh))

          ;; text node exactly like menu modal
          (let ((node (make-node
                       :x (+ bx (- (input-modal-scroll-x im)))
                       :y (+ by (/ (- bh line-h) 2))
                       :width 0
                       :height 0
                       :children (vector (input-modal-text im)))))
            (render-ui-modal-text-node node tform atlas
                                       (theme-color *default-theme* :ui-modal-text)))

          (gl:disable #x0C11))))))

(defun draw-search-modal (editor atlas)
  (let* ((vp (editor-viewport editor))
         (x (editor-viewport-x vp))
         (y (editor-viewport-y vp))
         (w (editor-viewport-width vp))
         (h (glyph-atlas-line-height atlas))
         (text (editor-search-modal-text editor)))
    ;; background
    (draw-colored-quad x y w h 0.2 0.2 0.2 0.9)
    ;; text
    (render-ui-modal-text-node
      (make-node :x (+ x 10)
                 :y (+ y 2)
                 :children (vector text))
      (make-identity-transform)
      atlas
      (theme-color *default-theme* :ui-modal-text))
    ;; cursor
    (let ((cx (+ x 10 (text-width atlas text))))
      (draw-colored-quad cx y 2 h 1 1 1 1))))
