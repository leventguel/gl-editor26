(defpackage :gl-editor.core.search.search-commands.search-commands
  (:use :cl)

  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer
                :buffer-lines
                :buffer-offset->flat
                :buffer-flat->offset
                :buffer-set-flat-span)
  (:import-from :gl-editor.core.search.match
                :match
                :match-start-offset
                :match-end-offset
                :match-column
                :match-line)
  (:import-from :gl-editor.core.search.search-engine
                :search-forward)
  (:import-from :gl-editor.core.search.search-ui
                :search-ui-state
                :search-ui-state-active
                :search-ui-state-pattern
                :search-ui-state-replacement
                :search-ui-state-pattern-offset
                :search-ui-state-search-offset
                :search-ui-state-replace-offset
                :search-ui-state-case-sensitive
                :search-ui-state-whole-word
                :search-ui-state-regex
                :activate-search
                :deactivate-search
                :search-ui-update-pattern
                :search-ui-next
                :search-ui-previous)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-search-state
                :editor-search-state-ui-state
		:editor-search-state-last-pattern
		:editor-search-state-last-replacement
		:editor-search-state-last-case-sensitive
		:editor-search-state-last-whole-word
		:editor-search-state-last-regex
                :editor-cursor-mutation
                :editor-buffer
                :editor-cursor-x
                :editor-cursor-y
                :set-editor-status-message
                :snapshot-editor-state)
  (:import-from :gl-editor.core.replace.replace-engine
                :replace-next
                :replace-previous
                :replace-all
                :replace-match)
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)

  (:export :search-open
           :search-close
           :search-update-pattern
           :search-update-replacement
           :search-next
           :search-previous
           :search-replace-next
           :search-replace-previous
           :search-replace-all
           :search-confirm))

(in-package :gl-editor.core.search.search-commands.search-commands)

;;; Search commands NEW ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defun search-open (editor)
  "Open search UI and reset search state."
  (let* ((state  (editor-search-state editor))
         (ui     (activate-search))
         (buf    (editor-buffer editor))
         (line   (editor-cursor-y editor))
         (col    (editor-cursor-x editor))
         (offset (cons line col))
         (start-offset (buffer-offset->flat buf offset)))
    ;; start searching from current cursor position
    (setf (search-ui-state-pattern-offset ui) start-offset)
    (setf (search-ui-state-search-offset ui) start-offset)
    (setf (search-ui-state-replace-offset ui) start-offset)   ;; ⭐ FIX
    (setf (editor-search-state-ui-state state) ui)
    (set-editor-status-message editor "Search: enter pattern")))

(defun search-close (editor)
  "Close search UI."
    (set-editor-status-message editor "")
    (let ((state (editor-search-state editor)))
      (deactivate-search (editor-search-state-ui-state state))))

(defun search-update-pattern (editor new-pattern)
  "Update search pattern and perform incremental search (no cursor movement)."
  (let* ((state (editor-search-state editor))
         (ui    (editor-search-state-ui-state state))
         (buf   (editor-buffer editor)))
    (search-ui-update-pattern ui new-pattern)
     ;; reset continuation for new pattern
    (setf (search-ui-state-search-offset ui)
          (search-ui-state-pattern-offset ui))
    (let ((match (search-ui-next ui buf)))
      (if match
          (set-editor-status-message editor "Match found")
          (set-editor-status-message editor "No match")))))

(defun search-update-replacement (editor new-replacement)
  "Update replacement text and reset replace continuation (no cursor movement)."
  (let* ((state (editor-search-state editor))
         (ui    (editor-search-state-ui-state state)))

    ;; update replacement text
    (setf (search-ui-state-replacement ui) new-replacement)

    ;; reset replace continuation offset
    (setf (search-ui-state-replace-offset ui)
          (search-ui-state-pattern-offset ui))

    ;; optional: preview replace-next without mutating buffer
    ;; (you can skip this if you don't want incremental preview)
    (let ((buf (editor-buffer editor)))
      (multiple-value-bind (replaced-p new-offset)
          (replace-next buf
                        (search-ui-state-pattern ui)
                        new-replacement
                        :start (search-ui-state-replace-offset ui)
                        :case-sensitive (search-ui-state-case-sensitive ui)
                        :whole-word     (search-ui-state-whole-word ui)
                        :regex          (search-ui-state-regex ui))
        (if replaced-p
            (set-editor-status-message editor "Replace target found")
            (set-editor-status-message editor "No replace target"))))))

(defun search-next (editor)
  "Find next match and move cursor."
  (let* ((state   (editor-search-state editor))
         (ui      (editor-search-state-ui-state state))
         (buf     (editor-buffer editor))
	 (pattern (search-ui-state-pattern ui))
         (match   (search-ui-next ui buf)))

    (unless (string= pattern "")
      (setf (editor-search-state-last-pattern state)
	    pattern))
    
    (setf (editor-search-state-last-case-sensitive state)
	  (search-ui-state-case-sensitive ui))
    
    (setf (editor-search-state-last-whole-word state)
	  (search-ui-state-whole-word ui))
    
    (setf (editor-search-state-last-regex state)
	  (search-ui-state-regex ui))
    
    (if match
        (progn
          (setf (editor-cursor-x editor) (match-end-offset match))
          (setf (editor-cursor-y editor) (match-line match))
          (setf (editor-cursor-mutation editor) :move)
          (sync-cursor-state editor)
          (set-editor-status-message editor "Match found"))
        (set-editor-status-message editor "No match"))))

(defun search-previous (editor)
  "Find previous match and move cursor."
  (let* ((state (editor-search-state editor))
         (ui    (editor-search-state-ui-state state))
         (buf   (editor-buffer editor))
	 (pattern (search-ui-state-pattern ui))
         (match (search-ui-previous ui buf)))

    (unless (string= pattern "")
      (setf (editor-search-state-last-pattern state)
	    pattern))
    
    (setf (editor-search-state-last-case-sensitive state)
	  (search-ui-state-case-sensitive ui))
    
    (setf (editor-search-state-last-whole-word state)
	  (search-ui-state-whole-word ui))
    
    (setf (editor-search-state-last-regex state)
	  (search-ui-state-regex ui))
    
    (if match
        (progn
          (setf (editor-cursor-x editor) (match-end-offset match))
          (setf (editor-cursor-y editor) (match-line match))
          (sync-cursor-state editor)
          (setf (editor-cursor-mutation editor) :move)
          (set-editor-status-message editor "Match found"))
        (set-editor-status-message editor "No match"))))

(defun search-replace-next (editor replacement)
  (let* ((state   (editor-search-state editor))
         (ui      (editor-search-state-ui-state state))
         (buf     (editor-buffer editor))
         (pattern (search-ui-state-pattern ui))
         (start   (search-ui-state-replace-offset ui))
         (cs      (search-ui-state-case-sensitive ui))
         (whole   (search-ui-state-whole-word ui))
         (regex   (search-ui-state-regex ui)))
    (format t "~&LINES BEFORE: ~S~%" (buffer-lines buf))

    ;; snapshot BEFORE mutation
    (snapshot-editor-state editor)

    (labels ((do-replace (start)
               (replace-next buf pattern replacement
                             :start start
                             :case-sensitive cs
                             :whole-word whole
                             :regex regex)))
      (multiple-value-bind (replaced-p new-offset)
          (do-replace start)
        (cond
          (replaced-p
           ;; normal forward replace
           (setf (search-ui-state-replace-offset ui) new-offset)
           (destructuring-bind (line . col)
               (buffer-flat->offset buf new-offset)
             (setf (editor-cursor-y editor) line)
             (setf (editor-cursor-x editor) col)
             (setf (editor-cursor-mutation editor) :move))
           (sync-cursor-state editor)
           (set-editor-status-message editor "Replaced")
           (format t "~&LINES AFTER:  ~S~%" (buffer-lines buf)))

          (t
           ;; wrap-around: try from start 0
           (multiple-value-bind (replaced-p2 new-offset2)
               (do-replace 0)
             (if replaced-p2
                 (progn
                   (setf (search-ui-state-replace-offset ui) new-offset2)
                   (destructuring-bind (line . col)
                       (buffer-flat->offset buf new-offset2)
                     (setf (editor-cursor-y editor) line)
                     (setf (editor-cursor-x editor) col)
                     (setf (editor-cursor-mutation editor) :move))
                   (sync-cursor-state editor)
                   (set-editor-status-message editor "Replaced (wrapped)")
                   (format t "~&LINES AFTER WRAP:  ~S~%" (buffer-lines buf)))
                 (set-editor-status-message editor "No match to replace")))))))))

(defun search-replace-previous (editor replacement)
  (let* ((state   (editor-search-state editor))
         (ui      (editor-search-state-ui-state state))
         (buf     (editor-buffer editor))
         (pattern (search-ui-state-pattern ui))
         (start   (search-ui-state-replace-offset ui))
         (cs      (search-ui-state-case-sensitive ui))
         (whole   (search-ui-state-whole-word ui))
         (regex   (search-ui-state-regex ui)))
    (format t "~&LINES BEFORE: ~S~%" (buffer-lines buf))

    ;; snapshot BEFORE mutation
    (snapshot-editor-state editor)

    (multiple-value-bind (replaced-p new-offset)
        (replace-previous buf pattern replacement
                      :start start
                      :case-sensitive cs
                      :whole-word whole
                      :regex regex)
      (if replaced-p
          (progn
            ;; update continuation offset
            (setf (search-ui-state-replace-offset ui) new-offset)

            ;; move cursor to new-offset
            (destructuring-bind (line . col)
                (buffer-flat->offset buf new-offset)
              (setf (editor-cursor-y editor) line)
              (setf (editor-cursor-x editor) col)
              (setf (editor-cursor-mutation editor) :move))

            ;; update curor state
            (sync-cursor-state editor)
            (set-editor-status-message editor "Replaced")
            (format t "~&LINES AFTER:  ~S~%" (buffer-lines buf)))
          (set-editor-status-message editor "No match to replace")))))

(defun search-replace-all (editor replacement)
  "Replace all matches of current pattern."
  (let* ((state (editor-search-state editor))
         (ui    (editor-search-state-ui-state state))
         (buf   (editor-buffer editor))
         (pattern (search-ui-state-pattern ui)))

    ;; snapshot BEFORE mutation
    (snapshot-editor-state editor)

    (let ((count (replace-all buf pattern replacement
                              :case-sensitive (search-ui-state-case-sensitive ui)
                              :whole-word     (search-ui-state-whole-word ui)
                              :regex          (search-ui-state-regex ui))))
      (set-editor-status-message editor
                                 (format nil "Replaced ~a occurrences" count))
      (setf (editor-cursor-mutation editor) :move)
      (sync-cursor-state editor))))

(defun search-confirm (editor pattern)
  (let* ((state      (editor-search-state editor))
         (ui         (editor-search-state-ui-state state))
	 (ui-pattern (search-ui-state-pattern ui))
	 (pattern    (if (and pattern
			      (> (length pattern) 0))
			 pattern
			 ui-pattern))
         (buf   (editor-buffer editor)))

    (unless (string= pattern "")
      (setf (editor-search-state-last-pattern state)
	    pattern))

    (setf (editor-search-state-last-case-sensitive state)
	  (search-ui-state-case-sensitive ui))
    
    (setf (editor-search-state-last-whole-word state)
	  (search-ui-state-whole-word ui))
    
    (setf (editor-search-state-last-regex state)
	  (search-ui-state-regex ui))
    
    (search-ui-update-pattern ui pattern)
    
    (let ((match (search-ui-next ui buf)))
      (if match
          (progn
            (setf (editor-cursor-x editor) (match-end-offset match))
            (setf (editor-cursor-y editor) (match-line match))
            (setf (editor-cursor-mutation editor) :move)
            (sync-cursor-state editor)
            (set-editor-status-message editor "Match found"))
          (set-editor-status-message editor "No match")))))
