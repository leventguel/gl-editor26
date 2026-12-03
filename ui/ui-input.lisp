(defpackage :gl-editor.ui.ui-input
  (:use :cl
        :gl-editor.core.config
        :gl-editor.render.menu-bar)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-char-width
                :glyph-atlas-line-height)
  (:import-from :gl-editor.core.search.search-ui
		:editor-search-state-ui-state
		:search-ui-state-active
		"SETF SEARCH-UI-STATE-ACTIVE"
		:search-ui-state-pattern
		"SETF SEARCH-UI-STATE-PATTERN"
		:search-ui-state-replacement
		"SETF SEARCH-UI-STATE-REPLACEMENT"
		:search-ui-state-active-field
		"SETF SEARCH-UI-STATE-ACTIVE-FIELD")
  (:import-from :gl-editor.core.editor.editor-state
                :editor-modal
                :editor-input-modal
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-buffer-browser
                :editor-file-browser
                :editor-search-state)
  (:import-from :gl-editor.render.render-text
                :text-width)
  (:import-from :gl-editor.render.editor
                :editor-click-at)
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
                :hide-file-browser
                :file-browser-key-handler
                :file-browser-click-handler)
  (:import-from :gl-editor.commands.commands
                :insert-character
                :search-open-command
                :search-close-command
                :search-update-pattern-command
                :search-next-command
                :search-previous-command
                :search-replace-next-command
                :search-replace-all-command
                :search-confirm-command)
  (:import-from :gl-editor.ui.ui-modal
                :modal-x
                :modal-y
                :modal-visible
                :modal-title
                :modal-items
                :modal-selected-index
                "SETF MODAL-SELECTED-INDEX"
                :input-modal-visible
                :show-modal
                :hide-modal
                :show-input-modal
                :hide-input-modal
                :handle-modal-selection
                :input-modal-insert-char
                :input-modal-backspace
                :input-modal-move-left
                :input-modal-move-right
                :input-modal-submit)
  (:import-from :gl-editor.ui.ui-core
                :ui-show-save-as)
  (:import-from :gl-editor.scroll.scroll-input
                :scrollbar-click-handler)
  (:export :menu-coordinates
           :modal-click-handler
           :switch-modal-menu
           :handle-ui-char-event
           :handle-ui-key-event
           :menu-click-handler
           :handle-ui-mouse-event))

(in-package :gl-editor.ui.ui-input)

(defun menu-coordinates (menu-name)
  (let* ((items '("FILE" "EDIT" "VIEW" "HELP"))
         (item-width 80)
         (menu-h (round (glyph-atlas-line-height *atlas*)))
         (idx (position menu-name items :test #'string=)))
    (values (* idx item-width) menu-h)))

(defun modal-click-handler (editor x y)
  (let ((m (editor-modal editor)))
    (when (modal-visible m)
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
             (vp (editor-viewport editor))
             (vp-w (editor-viewport-width vp))
             (w (min (+ content-w (* 2 pad-x))
                     (* 0.7 vp-w)))
             (item-h (* 1.0 line-h))
             (item-gap (* 0.3 line-h))
             (item-step (+ item-h item-gap))
             (items-start (+ (modal-y m) pad-top title-gap)))

        (let ((im (editor-input-modal editor)))
          (when (input-modal-visible im)
            (return-from modal-click-handler nil)))

        (loop for item in items
              for i from 0
              for iy = (+ items-start (* i item-step))
              do
              (when (and (eq (glfw:get-mouse-button :left glfw:*window*) :press)
                         (>= x (+ (modal-x m) pad-x))
                         (<= x (+ (modal-x m) pad-x (- w (* 2 pad-x))))
                         (>= y iy)
                         (<= y (+ iy item-h)))
                (handle-modal-selection editor item)
                (return-from modal-click-handler t))))
      nil)))

(defun switch-modal-menu (editor direction)
  (let* ((menus '("FILE" "EDIT" "VIEW" "HELP"))
         (current (modal-title (editor-modal editor)))
         (idx (position current menus :test #'string=))
         (new-idx (mod (+ idx direction) (length menus)))
         (new (nth new-idx menus)))

    (when (input-modal-visible (editor-input-modal editor))
      (return-from switch-modal-menu nil))

    (multiple-value-bind (mx my) (menu-coordinates new)
      (case new
        ("FILE"
         (show-modal editor "FILE"
                     '("Open…" "Open by name…" "Save…" "Save As…" "Switch Buffer…" "Close" "Quit")
                     :x mx :y my))
        ("EDIT"
         (show-modal editor "EDIT"
                     '("Undo" "Redo" "Cut" "Copy" "Paste")
                     :x mx :y my))
        ("VIEW"
         (show-modal editor "VIEW"
                     '("Toggle Preview Pane")
                     :x mx :y my))
        ("HELP"
         (show-modal editor "HELP"
                     '("About" "Documentation")
                     :x mx :y my))))
    new))

(defun handle-ui-char-event (editor codepoint)
  "Route character input to input-modal when active, otherwise let editor handle it."
  (when (and (integerp codepoint)
             (<= 32 codepoint 126)) ;; printable ASCII
    (when (input-modal-visible (editor-input-modal editor))
      (input-modal-insert-char editor (code-char codepoint))
      (return-from handle-ui-char-event t))

    ;; 2. SEARCH BAR ACTIVE → insert into search pattern
    (let* ((es (editor-search-state editor))
           (ui (editor-search-state-ui-state es)))
      (when (search-ui-state-active ui)
	(case (search-ui-state-active-field ui)

	  (:search
	   (let ((old (search-ui-state-pattern ui)))
	     (setf (search-ui-state-pattern ui)
		   (concatenate 'string old
				(string (code-char codepoint))))))
	  
	  (:replace
	   (let ((old (search-ui-state-replacement ui)))
	     (setf (search-ui-state-replacement ui)
		   (concatenate 'string old
				(string (code-char codepoint)))))))
      
	(return-from handle-ui-char-event t)))
  
  ;; UI did not consume → let editor see the char
  nil))

(defun handle-ui-key-event (editor key shift ctrl alt)
  (let ((m  (editor-modal editor))
        (im (editor-input-modal editor))
        (bb (editor-buffer-browser editor))
        (br (editor-file-browser editor)))

    ;; ------------------------------------------------------------
    ;; 1. MENU MODAL ACTIVE → UI fully owns keys
    ;; ------------------------------------------------------------
    (when (modal-visible m)
      (case key
        (:left
         (switch-modal-menu editor -1)
         (return-from handle-ui-key-event t))
        (:right
         (switch-modal-menu editor +1)
         (return-from handle-ui-key-event t))
        (:up
         (decf (modal-selected-index m))
         (when (< (modal-selected-index m) 0)
           (setf (modal-selected-index m)
                 (1- (length (modal-items m)))))
         (return-from handle-ui-key-event t))
        (:down
         (incf (modal-selected-index m))
         (when (>= (modal-selected-index m)
                   (length (modal-items m)))
           (setf (modal-selected-index m) 0))
         (return-from handle-ui-key-event t))

        (:enter
         (handle-modal-selection editor
                                 (nth (modal-selected-index m)
                                      (modal-items m)))
        (hide-modal editor)
        (return-from handle-ui-key-event t))

        (:escape
         (hide-modal editor)
         (return-from handle-ui-key-event t)))
      ;; modal visible → block editor
      (return-from handle-ui-key-event t))


    ;; ------------------------------------------------------------
    ;; 2. INPUT MODAL ACTIVE → UI fully owns keys
    ;; ------------------------------------------------------------
    (when (input-modal-visible im)
      (case key
        ;; Ctrl+Enter = submit
        (:enter
         (input-modal-submit editor)
         (return-from handle-ui-key-event t))
        ;; plain Enter does NOTHING
        (:backspace
         (input-modal-backspace editor)
         (return-from handle-ui-key-event t))
        (:left
         (input-modal-move-left editor)
         (return-from handle-ui-key-event t))
        (:right
         (input-modal-move-right editor)
         (return-from handle-ui-key-event t))
        (:escape
         (hide-input-modal editor)
         (return-from handle-ui-key-event t)))
      ;; input modal visible → block editor
      (return-from handle-ui-key-event t))


    ;; ------------------------------------------------------------
    ;; 3. SEARCH BAR ACTIVE → handle keys
    ;; ------------------------------------------------------------
    (let* ((es (editor-search-state editor))
           (ui (editor-search-state-ui-state es)))
      (when (search-ui-state-active ui)
        (case key
	  (:backspace
	   (case (search-ui-state-active-field ui)
	     
	     (:search
	      (let* ((old (search-ui-state-pattern ui))
		     (len (length old)))
		(when (> len 0)
		  (setf (search-ui-state-pattern ui)
			(subseq old 0 (1- len))))))
	     
	     (:replace
	      (let* ((old (search-ui-state-replacement ui))
		     (len (length old)))
		(when (> len 0)
		  (setf (search-ui-state-replacement ui)
			(subseq old 0 (1- len)))))))
	   
	   (return-from handle-ui-key-event t))
	  
	  (:tab
	   (setf (search-ui-state-active-field ui)
		 (case (search-ui-state-active-field ui)
		   (:search  :replace)
		   (:replace :search)
		   (t        :search)))
	   (return-from handle-ui-key-event t))

	  (:enter
	   (case (search-ui-state-active-field ui)
	     
	     (:search
	      (search-next-command editor))
	     
	     (:replace
	      (let ((replacement
		     (search-ui-state-replacement ui)))
		(search-replace-next-command
		 editor
		 replacement))))
	   
	   (return-from handle-ui-key-event t))
	  
          (:escape
           ;; clear pattern/replacement (or deactivate if you want)
           ;;(setf (search-ui-state-pattern ui) "")
	   ;;(setf (search-ui-state-replacement ui) "")
           (setf (search-ui-state-active ui) nil)
           ;; optionally: (setf (search-ui-state-active ui) nil)
           (return-from handle-ui-key-event t))

          (:left
           ;; optional: move cursor left inside search bar
           (return-from handle-ui-key-event t))

          (:right
           ;; optional: move cursor right inside search bar
           (return-from handle-ui-key-event t))))

      ;; search bar consumed key → block editor
      )

    ;; ------------------------------------------------------------
    ;; 4. BUFFER BROWSER ACTIVE → UI owns ↑ ↓ Enter Escape
    ;; ------------------------------------------------------------
    (when (buffer-browser-visible bb)
      (case key
        (:up
         (buffer-browser-key-handler editor :up)
         (return-from handle-ui-key-event t))
        (:down
         (buffer-browser-key-handler editor :down)
         (return-from handle-ui-key-event t))
        (:enter
         (buffer-browser-key-handler editor :enter)
         (return-from handle-ui-key-event t))
        (:escape
         (hide-buffer-browser editor)
         (return-from handle-ui-key-event t)))
      ;; file browser visible → block editor
      (return-from handle-ui-key-event t))

    ;; ------------------------------------------------------------
    ;; 5. FILE BROWSER ACTIVE → UI owns ↑ ↓ Enter Escape
    ;; ------------------------------------------------------------
    (when (file-browser-visible br)
      (case key
        (:up
         (file-browser-key-handler editor :up)
         (return-from handle-ui-key-event t))
        (:down
         (file-browser-key-handler editor :down)
         (return-from handle-ui-key-event t))
        (:enter
         (file-browser-key-handler editor :enter)
         (return-from handle-ui-key-event t))
        (:escape
         (hide-file-browser editor)
         (return-from handle-ui-key-event t)))
      ;; file browser visible → block editor
      (return-from handle-ui-key-event t))

    ;; ------------------------------------------------------------
    ;; 6. GLOBAL UI KEYS (no modal, no input-modal)
    ;; ------------------------------------------------------------

    (case key
      (:escape
       (when (file-browser-visible br)
         (hide-file-browser editor)
         (return-from handle-ui-key-event t)))

      ;; Enter should NOT open menu unless you explicitly want it
      ;; Remove this if you don't want Enter to trigger menu
      ;; (:enter
      ;;   (menu-click-handler editor 0 0)
      ;;   (return-from handle-ui-key-event t))

      (:enter
       (when (and shift ctrl)
       (menu-click-handler editor 0 0)
       (return-from handle-ui-key-event t)))

      (:s
       (when (and shift ctrl)
         (ui-show-save-as editor)
         (return-from handle-ui-key-event t)))

      (:f
       (when (and ctrl shift)
         (let* ((es (editor-search-state editor))
                (ui (editor-search-state-ui-state es)))
           (setf (search-ui-state-active ui) t))))
      
      (:h
       (when ctrl
         (search-replace-next-command editor "")
         (when shift
           (search-replace-all-command editor ""))))

      )
    ;; ------------------------------------------------------------
    ;; 7. UI did not consume → editor may handle key
    ;; ------------------------------------------------------------
    nil))

(defun menu-click-handler (editor x y)
  (let* ((items '("FILE" "EDIT" "VIEW" "HELP"))
         (menu-h (round (glyph-atlas-line-height *atlas*)))
         (start-x 0)
         (item-width 80))

    (let ((total-width (* item-width (length items))))
      (when (or (> y menu-h)
                (> x total-width))
        (return-from menu-click-handler nil)))

    (when (input-modal-visible (editor-input-modal editor))
      (return-from menu-click-handler nil))

    (when (<= y menu-h)   ;; click is inside the menu bar
      (loop for item in items
            for ix from start-x by item-width
            do
            (when (and (>= x ix)
                       (< x (+ ix item-width)))
              (case item
                ("FILE"
                 (show-modal editor "FILE"
                             '("Open…" "Open by name…" "Save…" "Save As…" "Switch Buffer…" "Close" "Quit")
                             :x ix :y menu-h))
                ("EDIT"
                 (show-modal editor "EDIT"
                             '("Undo" "Redo" "Cut" "Copy" "Paste")
                             :x ix :y menu-h))
                ("VIEW"
                 (show-modal editor "VIEW"
                             '("Toggle Preview Pane")
                             :x ix :y menu-h))
                ("HELP"
                 (show-modal editor "HELP"
                             '("About" "Documentation")
                             :x ix :y menu-h)))
              (return-from menu-click-handler t))))
    nil))

(defun handle-ui-mouse-event (editor x y)
  ;; 1. UI menu clicks
  (when (menu-click-handler editor x y)
    (return-from handle-ui-mouse-event t))

  ;; 1.5 Modal item clicks
  (when (modal-click-handler editor x y)
    (return-from handle-ui-mouse-event t))

  ;; 1.6 Buffer browser clicks   <—— ADD THIS
  (when (buffer-browser-click-handler editor x y)
    (return-from handle-ui-mouse-event t))

  ;; 1.7 File browser clicks   <—— ADD THIS
  (when (file-browser-click-handler editor x y)
    (return-from handle-ui-mouse-event t))

  ;; 2. Scrollbar clicks
  (when (scrollbar-click-handler editor x y)
    (return-from handle-ui-mouse-event t))

  ;; 3. Editor content clicks
  (let* ((vp   (editor-viewport editor))
         (ex   (editor-viewport-x vp))
         (ey   (editor-viewport-y vp))
         (ew   (editor-viewport-width vp))
         (eh   (editor-viewport-height vp))
         (mx   (- x ex))
         (my   (- y ey)))
    (when (and (>= mx 0) (< mx ew)
               (>= my 0) (< my eh))
      (editor-click-at editor mx my)
      (return-from handle-ui-mouse-event t)))

  nil)
