(defpackage :gl-editor.render.editor
  (:use :cl :glfw
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.fonts.glyph-atlas
        :gl-editor.core.buffer.buffer-core
        :gl-editor.core.terminal.terminal-state
        :gl-editor.core.editor.editor-state
        :gl-editor.core.state-dependents.visual-lines
        :gl-editor.core.state-dependents.layout
        :gl-editor.render.render-node
        :gl-editor.render.render-scrollbars)
  (:import-from :gl-editor.core.search.search-ui
                :search-ui-state-active
                :editor-search-state-ui-state)
  (:export :recompute-editor-geometry
           :recompute-layout
           :recompute-scrollbars
           :render-editor-content-no-layout
           :render-editor-content
           :redraw-editor
           :editor-resize-handle
           :editor-click-at
           :editor-update-cursor
           :toggle-wrap-mode
           :toggle-follow-cursor
	   :toggle-search
           :toggle-terminal))

(in-package :gl-editor.render.editor)

(defun recompute-editor-geometry (editor)
  (destructuring-bind (fb-w fb-h)
      (glfw:get-framebuffer-size glfw:*window*)

    (let* ((menu-h     (round (glyph-atlas-line-height *atlas*)))
           (line-h     (round (glyph-atlas-line-height *atlas*))) ;; header-h
           (search-h   (round (glyph-atlas-line-height *atlas*))) ;; input-h
           (status-h (round (* 2 (glyph-atlas-line-height *atlas*))))
           (scroll-h *scrollbar-height*)
           (scroll-w *scrollbar-width*)
           (terminal-h *terminal-height*) ;; terminal-h

           ;; search bar active?
           (search-active
             (search-ui-state-active
               (editor-search-state-ui-state
                 (editor-search-state editor))))

           (term (editor-terminal editor))
           (terminal-active (terminal-active-p term))

           ;; total search bar height when active
           (search-total-h (if search-active
                               (+ line-h search-h)
                               0))

           (terminal-total-h (if terminal-active
                                 terminal-h
                                 0))

           (editor-w (- fb-w scroll-w))
           (vp       (editor-viewport editor))

           (editor-h (- fb-h
			menu-h
                        search-total-h
                        status-h
                        scroll-h
                        terminal-total-h
                        )))

      ;; terminal viewport
      (setf (terminal-viewport-x term) 0)

      ;; old one
      (setf (terminal-viewport-y term)
            (- fb-h terminal-total-h))

      (setf (terminal-viewport-width term) editor-w)
      (setf (terminal-viewport-height term) terminal-h)

      ;; editor viewport
      (setf (editor-viewport editor)
            (make-editor-viewport
             :x 0
             :y menu-h
             :width editor-w
             :height editor-h))

      (values menu-h editor-w editor-h search-total-h status-h scroll-h terminal-h))))

(defun recompute-layout (editor)
  "Rebuild layout using current viewport width and atlas metrics."
  ;; the only time the layout gets to really be initialized with some real
  ;; computable values or fixed values
  ;; i.e. don't use visual-layout-char-width or visual-layout-line-height here
  ;; they have no values set as default
  ;; instead we borrows the values whatever the atlas gives us
  
  (let* ((buffer      (editor-buffer editor))
	 (char-width  (round (glyph-atlas-char-width *atlas*)))
	 (line-height (round (glyph-atlas-line-height *atlas*)))
         (search-h    (round (glyph-atlas-line-height *atlas*)))
         (vp          (editor-viewport editor))
         (nodes       (layout-buffer editor buffer char-width line-height
                                     (editor-viewport-width vp) *atlas*)))
    (setf (editor-nodes editor) nodes)
    nodes))

(defun recompute-scrollbars (editor)
  "Compute max scroll ranges based on visual layout and viewport."
  (let* ((vp            (editor-viewport editor))
         (layout        (editor-visual-lines editor))
         (line-height   (visual-layout-default-line-height layout))
         (char-width    (visual-layout-default-char-width layout))
         (buffer        (editor-buffer editor))
         (total-cols    (buffer-max-line-length buffer))
         (total-rows    (visual-layout-total-rows layout))
         (viewport-cols (floor (editor-viewport-width vp) char-width))
         (viewport-rows (floor (editor-viewport-height vp) line-height))
         (max-x         (max 0 (- total-cols viewport-cols)))
         (max-y         (max 0 (- total-rows viewport-rows))))
    
    (format t "~&char-width=~S~%" char-width)
    (format t "~&line-height=~S~%" line-height)
    
    (values max-x max-y)
    
    ;; caller (scroll logic) uses these to clamp scroll-x / scroll-y
    ))

(defun render-editor-content-no-layout (editor)
  "Render using existing layout/nodes, no recompute."
  (let* ((vp          (editor-viewport editor))
         (layout      (editor-visual-lines editor))
         (char-width  (visual-layout-default-char-width layout))
         (line-height (visual-layout-default-line-height layout))
         (nodes       (editor-nodes editor))
         ;(dx (- (editor-viewport-x vp) (* (editor-scroll-x editor) char-width)))
         ;(dy (- (editor-viewport-y vp) (* (editor-scroll-y editor) line-height)))
         ;(tform (translate (make-identity-transform) dx dy))
         (tform (make-identity-transform)))
    (render-node-tree nodes *atlas* tform editor)))

(defun render-editor-content (editor)
  "Recompute layout and render editor content inside viewport."
  (let* ((vp          (editor-viewport editor))
         (layout      (editor-visual-lines editor))
         (char-width  (visual-layout-default-char-width layout))
         (line-height (visual-layout-default-line-height layout))
         (search-h    (visual-layout-default-line-height layout))
         (menu-h      (round (glyph-atlas-line-height *atlas*)))
         ;;(nodes       (recompute-layout editor))
	 (nodes       (editor-nodes editor))
         (dx (+ 0
                (- (* (editor-scroll-x editor) char-width))))
         (dy (+ 0
                (- (* (editor-scroll-y editor) line-height))))
         (tform (translate (make-identity-transform) dx dy)))
    (render-node-tree nodes *atlas* tform editor)))

(defun redraw-editor (editor)
  "Full redraw: layout + content + scrollbars + swap."
  (let* ((vp          (editor-viewport editor))
         (layout      (editor-visual-lines editor))
         (char-width  (visual-layout-default-char-width layout))
         (line-height (visual-layout-default-line-height layout))
         (menu-h      (round (glyph-atlas-line-height *atlas*)))
         (nodes       (recompute-layout editor))
         (dx (+ 0
                (- (* (editor-scroll-x editor) char-width))))
         (dy (+ 0
                (- (* (editor-scroll-y editor) line-height))))
         (tform (translate (make-identity-transform) dx dy)))
    (render-node-tree nodes *atlas* tform editor)
    (render-scrollbars editor)
    (glfw:swap-buffers)))

(defun editor-resize-handle (editor w h)
  (recompute-editor-geometry editor)
  (recompute-layout editor))

(defun editor-click-at (editor mx my)
  (format t "~&[EDITOR-CLICK] mx=~A my=~A~%" mx my)
  (let* ((layout (editor-visual-lines editor))
         (char-w (visual-layout-default-char-width layout))
         (line-h (visual-layout-default-line-height layout))
         (v-col  (floor (/ mx char-w)))
         (v-row  (floor (/ my line-h))))

    ;; convert visual → logical
    (multiple-value-bind (logical-col logical-line)
        (visual->logical editor v-row v-col)

      ;; update cursor
      (setf (editor-cursor-x editor) logical-col)
      (setf (editor-cursor-y editor) logical-line)

      ;; reset selection unless shift is held    
      (setf (editor-selection-active-p editor) nil))))

;; ------------------------------------------------------------
;; Cursor update (optional)
;; ------------------------------------------------------------
(defun editor-update-cursor (editor mx my)
  (let* ((layout (editor-visual-lines editor))
         (char-w (visual-layout-default-char-width layout))
         (line-h (visual-layout-default-line-height layout))
         (v-col  (floor (/ mx char-w)))
         (v-row  (floor (/ my line-h))))
    (multiple-value-bind (lx ly)
        (visual->logical editor v-row v-col)
      (setf (editor-cursor-x editor) lx)
      (setf (editor-cursor-y editor) ly))))

(defun toggle-wrap-mode (editor)

  (if (editor-wrap-mode editor)
      ;; wrap ON → turn OFF
      (progn

        ;; restore previous scroll
        (setf (editor-scroll-x editor) (editor-prev-scroll-x editor))
        (setf (editor-scroll-y editor) (editor-prev-scroll-y editor))
        (setf (editor-wrap-mode editor) nil)

        ;;(recompute-layout editor)

	(multiple-value-bind (max-x max-y)
            (recompute-scrollbars editor)

          (setf (editor-scroll-x editor)
		(min (editor-scroll-x editor) max-x))

          (setf (editor-scroll-y editor)
                (min (editor-scroll-y editor) max-y)))

        (set-editor-status-message editor "WRAP-MODE TOGGLED!" 2.0))

      ;; wrap OFF → turn ON
      (progn

        ;; remember current scroll for later restore
        (setf (editor-prev-scroll-x editor) (or (editor-scroll-x editor) 0))
        (setf (editor-prev-scroll-y editor) (or (editor-scroll-y editor) 1))
        (setf (editor-wrap-mode editor) t)

        ;; choose where you want to start; top:
        (setf (editor-scroll-x editor) (min 0 (editor-prev-scroll-x editor)))
        (setf (editor-scroll-y editor) (max 1 (editor-prev-scroll-y editor)))

        ;;(recompute-layout editor)

        (multiple-value-bind (max-x max-y)
            (recompute-scrollbars editor)

          (setf (editor-scroll-x editor)
                (min (editor-scroll-x editor) max-x))

          (setf (editor-scroll-y editor)
                (max (editor-scroll-y editor) max-y))
	  )

        (set-editor-status-message editor "WRAP-MODE TOGGLED!" 2.0)

	)))

(defun toggle-follow-cursor (editor)
  (setf (editor-follow-cursor-p editor)
        (not (editor-follow-cursor-p editor)))
  (set-editor-status-message
   editor
   (format nil "FOLLOW-CURSOR: ~A"
           (if (editor-follow-cursor-p editor) "ON" "OFF"))
   2.0))

(defun toggle-search (editor)

  (let ((ui
         (editor-search-state-ui-state
          (editor-search-state editor))))

    (setf (search-ui-state-active ui)
          (not (search-ui-state-active ui))))

  (recompute-editor-geometry editor)
  (recompute-layout editor))

(defun terminal-clamp-scroll (editor)
  (let* ((term         (editor-terminal editor))
         (lines        (terminal-lines term))
         (h            (terminal-viewport-height term))
	 (layout       (editor-visual-lines editor))
	 (line-height  (visual-layout-default-line-height layout))
         (visible-rows (max 0 (floor (/ (- h line-height) line-height))))
         (max-scroll   (max 0 (- (length lines) visible-rows))))
    (setf (terminal-scroll-y term)
          (min (terminal-scroll-y term) max-scroll))))

(defun toggle-terminal (editor)
  (let ((term (editor-terminal editor)))
    
    (setf (terminal-active-p term)
          (not (terminal-active-p term)))

    (when (terminal-active-p term)
      ;; default backend
      (setf (terminal-backend-type term) :lisp-repl)
      (setf (terminal-repl-package term) :cl-user))

    ;; recompute geometry
    (recompute-editor-geometry editor)
    (recompute-layout editor)

    ;; CLAMP SCROLL-Y HERE
    (terminal-clamp-scroll editor)))
