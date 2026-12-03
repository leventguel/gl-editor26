(defpackage :gl-editor.core.search.search-ui
  (:use :cl)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-lines
                :buffer-length)
  (:import-from :gl-editor.core.search.match
                :match-start-offset
                :match-end-offset)
  (:import-from :gl-editor.core.search.search-engine
                :search-forward
                :search-backward)
  (:export :search-ui-state
           :make-search-ui-state
           "SETF SEARCH-UI-STATE"
           :search-ui-state-active
           "SETF SEARCH-UI-STATE-ACTIVE"
           :search-ui-state-pattern
           "SETF SEARCH-UI-STATE-PATTERN"
           :search-ui-state-replacement
           "SETF SEARCH-UI-STATE-REPLACEMENT"
           :search-ui-state-pattern-offset
           "SETF SEARCH-UI-STATE-PATTERN-OFFSET"
           :search-ui-state-search-offset
           "SETF SEARCH-UI-STATE-SEARCH-OFFSET"
           :search-ui-state-replace-offset
           "SETF SEARCH-UI-STATE-REPLACE-OFFSET"
           :search-ui-state-case-sensitive
	   "SETF SEARCH-UI-STATE-CASE-SENSITIVE"
           :search-ui-state-whole-word
	   "SETF SEARCH-UI-STATE-WHOLE-WORD"
           :search-ui-state-regex
	   "SETF SEARCH-UI-STATE-REGEX"
           :search-ui-state-active-field
	   "SETF SEARCH-UI-STATE-ACTIVE-FIELD"
           :editor-search-state
           :editor-search-state-ui-state
	   "SETF EDITOR-SEARCH-STATE-UI-STATE"
	   :editor-search-state-last-pattern
	   "SETF EDITOR-SEARCH-STATE-LAST-PATTERN"
	   :editor-search-state-last-replacement
	   "SETF EDITOR-SEARCH-STATE-LAST-REPLACEMENT"
	   :editor-search-state-last-case-sensitive
	   "SETF EDITOR-SEARCH-STATE-LAST-CASE-SENSITIVE"
	   :editor-search-state-last-whole-word
	   "SETF EDITOR-SEARCH-STATE-LAST-WHOLE-WORD"
	   :editor-search-state-last-regex
	   "SETF EDITOR-SEARCH-STATE-LAST-REGEX"
           :make-editor-search-state
           :init-editor-search-state
           :activate-search
           :deactivate-search
           :search-ui-update-pattern
           :search-ui-update-replacement
           :search-ui-next
           :search-ui-previous))

(in-package :gl-editor.core.search.search-ui)

(defstruct search-ui-state
  active
  pattern
  replacement
  pattern-offset
  search-offset
  replace-offset
  case-sensitive
  whole-word
  regex
  active-field)

(defstruct editor-search-state
  ui-state
  last-pattern
  last-replacement
  last-case-sensitive
  last-whole-word
  last-regex)   ;; instance of search-ui-state

(defun init-editor-search-state ()
  (make-editor-search-state
   :ui-state (make-search-ui-state
              :active nil
              :pattern ""
              :replacement ""
              :pattern-offset 0
              :search-offset 0
              :replace-offset 0
              :case-sensitive t
              :whole-word nil
              :regex nil
              :active-field :search)
   :last-pattern ""
   :last-replacement ""
   :last-case-sensitive t
   :last-whole-word nil
   :last-regex nil))

(defun activate-search ()
  (make-search-ui-state :active t))

(defun deactivate-search (state)
  (setf (search-ui-state-active state) nil))

(defun search-ui-update-pattern (state new-pattern)
  ;; update pattern
  (setf (search-ui-state-pattern state) new-pattern)

  ;; reset continuation offsets
  (setf (search-ui-state-search-offset state) 0)
  (setf (search-ui-state-replace-offset state) 0)

  ;; reset match info
  (setf (search-ui-state-pattern-offset state) 0)
  ;; if you have match-start/end slots, reset them too
)

(defun search-ui-update-replacement (state new-replacement)
  (setf (search-ui-state-replacement state) new-replacement)
  (setf (search-ui-state-replace-offset state) 0))

(defun search-ui-next (state buffer)
  (let ((m (search-forward buffer
                           (search-ui-state-pattern state)
                           :start (search-ui-state-search-offset state)
                           :case-sensitive (search-ui-state-case-sensitive state)
                           :whole-word (search-ui-state-whole-word state)
                           :regex (search-ui-state-regex state))))

    (if m
        (progn
          (setf (search-ui-state-search-offset state)
                (max 0 (match-end-offset m)))
          m)
        ;; wrap-around
        (let ((m2 (search-forward buffer
                                 (search-ui-state-pattern state)
                                 :start 0
                                 :case-sensitive (search-ui-state-case-sensitive state)
                                 :whole-word (search-ui-state-whole-word state)
                                 :regex (search-ui-state-regex state))))
          (when m2
            (setf (search-ui-state-search-offset state)
                  (max 0 (match-end-offset m2))))

          m2))))

(defun search-ui-previous (state buffer)
  (let ((pattern        (search-ui-state-pattern state))
        (case-sensitive (search-ui-state-case-sensitive state))
        (whole-word     (search-ui-state-whole-word state))
        (regex          (search-ui-state-regex state))
        (start          (search-ui-state-search-offset state)))

    (let ((m (search-backward buffer pattern
                              :start start
                              :case-sensitive case-sensitive
                              :whole-word whole-word
                              :regex regex)))
      (if m
          (progn
            (setf (search-ui-state-search-offset state)
                  (max 0 (1- (match-start-offset m))))
            m)

        ;; 2. Wrap-around: search from end of buffer
        (let* ((buf-len (buffer-length buffer))
               (m2 (search-backward buffer pattern
                                    :start buf-len
                                    :case-sensitive case-sensitive
                                    :whole-word whole-word
                                    :regex regex)))
          (when m2
            (setf (search-ui-state-search-offset state)
                  (max 0 (1- (match-start-offset m2)))))
          m2)))))
