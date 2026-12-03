(defpackage :gl-editor.app.main
  (:use :cl
        :glfw
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.core.gl-init
        :gl-editor.fonts.glyph-atlas
        :gl-editor.fonts.font-metrics
        :gl-editor.fonts.font-loader
        :gl-editor.core.buffer.buffer-core
        :gl-editor.core.terminal.terminal-state
        :gl-editor.core.terminal.terminal-backend
        :gl-editor.core.terminal.terminal-dispatch
        :gl-editor.core.terminal.terminal-input
        :gl-editor.core.terminal.terminal-scroll
        :gl-editor.core.editor.editor-state
        :gl-editor.core.state-dependents.visual-lines
        :gl-editor.core.state-dependents.editor-area-layout
        :gl-editor.core.state-dependents.cursor-state
        :gl-editor.core.state-dependents.layout
        :gl-editor.core.state-dependents.patch-pasting
        :gl-editor.canonical.canonical
        :gl-editor.selection.selection
        :gl-editor.selection.selection-geometry
        :gl-editor.selection.selection-controller
        :gl-editor.canonical-helpers.canonical-helpers
        :gl-editor.render.render-node
        :gl-editor.render.render-math
        :gl-editor.render.render-text
        :gl-editor.render.menu-bar
        :gl-editor.render.editor
        :gl-editor.render.search-bar
        :gl-editor.render.terminal
        :gl-editor.render.status-line
        :gl-editor.render.render-scrollbars
        :gl-editor.model.editor-model
        :gl-editor.file-actions.file-action
        :gl-editor.browsers.buffer-browser
        :gl-editor.browsers.file-browser
        :gl-editor.clipboard.clipboard-entry
        :gl-editor.clipboard.clipboard
        :gl-editor.clipboard.replay
        :gl-editor.ops.block-ops
        :gl-editor.commands.movement
        :gl-editor.commands.modes
        :gl-editor.commands.visual-layout-helpers
        :gl-editor.commands.commands
        :gl-editor.scroll.scroll-logic
        :gl-editor.scroll.scroll-input
        :gl-editor.ui.ui-modal
        :gl-editor.ui.ui-input
        :gl-editor.ui.ui-logic
        :gl-editor.editor.editor-init
        :gl-editor.editor.editor-pointer
        :gl-editor.editor.input)
  (:export #:run
           #:run-thread))

(in-package :gl-editor.app.main)

(defvar *gl-thread* nil)

(glfw:def-char-callback editor-char-handler (window codepoint)
  (declare (ignore window))

  (format t "~&Codepoint: ~A~&" codepoint)

  (unless (keywordp codepoint)

    (let* ((ed *current-editor*)
           (ch (char-code codepoint))
           (term (terminal-active-p (editor-terminal ed))))

      (when ch
        ;; TERMINAL TAKES PRIORITY
        (when term
          (handle-terminal-char-event ed ch)
          (return-from editor-char-handler nil))

        (when (handle-ui-char-event ed ch)
        (return-from editor-char-handler nil))

        (handle-char-event ed ch))

      (recompute-layout ed))))

(glfw:def-key-callback editor-key-handler (window key scancode action mods)
  (declare (ignore scancode))

  (when (member action '(:press :repeat))
    (let* ((shift (member :shift mods))
           (ctrl  (member :control mods))
           (alt   (member (or :alt :left-alt :right-alt) mods)))

      ;; TERMINAL TAKES PRIORITY
      (when (terminal-active-p (editor-terminal *current-editor*))
        (handle-terminal-key-event *current-editor* key shift ctrl alt)
        (return-from editor-key-handler nil))

      (when (handle-ui-key-event *current-editor* key shift ctrl alt)
        (return-from editor-key-handler nil))

      (handle-key-event *current-editor* key shift ctrl alt window)))
  (recompute-layout *current-editor*))

(glfw:def-mouse-button-callback editor-mouse-handler (window button action mods)
  (declare (ignore mods))
  (cond
    ((and (eq button :left) (eq action :press))
     (let* ((pos (glfw:get-cursor-position window))
            (mx  (first pos))
            (my  (second pos)))
       (handle-ui-mouse-event *current-editor* mx my)))
    ((and (eq button :left) (eq action :release))
     (setf (editor-dragging-scrollbar *current-editor*) nil)))
  (recompute-layout *current-editor*))

(glfw:def-cursor-pos-callback editor-cursor-handler (window mx my)
  (declare (ignore window))
  (on-cursor-pos window mx my)
  (update-buffer-browser-hover *current-editor* mx my)
  (update-file-browser-hover *current-editor* mx my)
  (recompute-layout *current-editor*))

(glfw:def-scroll-callback editor-scroll-handler (window dx dy)
  (declare (ignore window))
  (on-scroll window dx dy)
  (recompute-layout *current-editor*))

(glfw:def-window-size-callback editor-resize-handler (window w h)
  (declare (ignore window))
  (editor-resize-handle *current-editor* w h))

(defun run (&key (mode :visual-rectangular))
  (float-features:with-float-traps-masked (:invalid :divide-by-zero :overflow)
    (glfw:with-init
        (%glfw:window-hint :context-version-major 3)
      (%glfw:window-hint :context-version-minor 3)

      (glfw:with-window (:width *window-width* :height *window-height* :title "GL Editor")

        (setf *atlas* (load-font *font-path* *font-size*))

        (let* ((editor (make-editor-model)))
          (init-editor-view editor *atlas* *atlas* *window-width* *window-height*)
          (setf (editor-modal editor)
                (make-modal :visible nil :title "" :items nil :selected-index 0))
          (setq *current-editor* editor)
          (set-editor-mode editor mode)

          (init-gl)
          (gl:clear-color 0.1 0.1 0.1 1.0)

          (glfw:set-char-callback 'editor-char-handler)
          (glfw:set-key-callback 'editor-key-handler)
          (glfw:set-cursor-position-callback 'editor-cursor-handler)
          (glfw:set-scroll-callback 'editor-scroll-handler)
          (glfw:set-mouse-button-callback 'editor-mouse-handler)
          (glfw:set-window-size-callback 'editor-resize-handler)

          (init-editor-ui editor)
          ;;(recompute-editor-geometry editor)
          ;;(recompute-layout editor)

          (loop until (cl-glfw3:window-should-close-p)
                do
                (glfw:poll-events)

                ;; full-window viewport + projection
                (destructuring-bind (fb-w fb-h)
                    (glfw:get-framebuffer-size glfw:*window*)
                  (gl:viewport 0 0 fb-w fb-h)
                  (set-ortho-projection fb-w fb-h)

                  (gl:clear :color-buffer-bit)

                  ;; DEBUG: print framebuffer + window size + viewport
                  #+debug
                  (let ((vp (editor-viewport editor)))
                    (destructuring-bind (win-w win-h)
                        (glfw:get-window-size glfw:*window*)
                      (format t "~&FRAME fb=(~A,~A) win=(~A,~A) vp=(~A,~A,~A,~A) scroll-y=~A~%"
                              fb-w fb-h
                              win-w win-h
                              (editor-viewport-x vp)
                              (editor-viewport-y vp)
                              (editor-viewport-width vp)
                              (editor-viewport-height vp)
                              (editor-scroll-y editor))))

                  ;; cursor blink
                  (let ((now (glfw:get-time)))
                    (when (> (- now (editor-last-blink-time editor)) 0.5)
                      (setf (editor-last-blink-time editor) now)
                      (setf (editor-cursor-visible-p editor)
                            (not (editor-cursor-visible-p editor)))))

                  ;; menu in full-window space
                  (draw-menu-bar editor *atlas*)

                  (let* ((vp    (editor-viewport editor))
                         (ex    (editor-viewport-x vp))
                         (ey    (editor-viewport-y vp))
                         (ew    (editor-viewport-width vp))
                         (eh    (editor-viewport-height vp))
                         (ey-gl (- fb-h (+ ey eh))))

                    ;; set GL viewport to editor area
                    (gl:viewport ex ey-gl ew eh)
                    (set-ortho-projection ew eh)

                    ;; editor content inside its viewport
                    (render-editor-content editor)

                    ;; restore full-window viewport for status + scrollbars
                    (destructuring-bind (fb-w fb-h)
                        (glfw:get-framebuffer-size glfw:*window*)
                      (gl:viewport 0 0 fb-w fb-h)
                      (set-ortho-projection fb-w fb-h)))

                    ;; Any UI element that physically overlaps the editor viewport must be drawn
                    ;; after the editor viewport is drawn, because the editor viewport is a
                    ;; separate GL viewport with its own projection and its own draw pass
                    ;; placing modals before the editor viewport and right after menu seems
                    ;; tempting but it causes rendering bugs. beware!

                    ;; modal menu elements in full-window space
                    (draw-modal editor *atlas*)

                    ;; draw search-bar in full-window space
                    (draw-search-bar editor *atlas*)
                    ;;(recompute-editor-geometry editor)
                    ;;(recompute-layout editor)

                    ;; draw terminal in full-window space
                    (draw-terminal-panel editor *atlas*)
                    ;;(recompute-editor-geometry editor)
                    ;;(recompute-layout editor)

                    ;; status line in full-window space
                    (let ((clear-time (editor-status-message-clear-time editor)))
                      (when (and clear-time
                                 (> (glfw:get-time) clear-time))
                        (set-editor-status-message editor "")))

                    (draw-status-line editor *atlas*)

                    ;; scrollbars in full-window space
                    (render-scrollbars editor)

                    (glfw:swap-buffers))))))))

(defun run-thread ()
  (setf *gl-thread*
        (bt:make-thread
         (lambda ()
           (let ((*standard-output* *terminal-io*)
                 (*error-output* *terminal-io*))
             (run :mode :linear)))
         :name "gl-editor")))
