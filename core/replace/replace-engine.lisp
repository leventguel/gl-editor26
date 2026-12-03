(defpackage :gl-editor.core.replace.replace-engine
  (:use :cl)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-lines
                :buffer-set-flat-span)
  (:import-from :gl-editor.core.search.match
                :match-start-offset
                :match-end-offset)
  (:import-from :gl-editor.core.search.search-regex
                :regex-search
                :regex-find-all)
  (:import-from :gl-editor.core.search.search-engine
                :search-forward
                :search-backward
                :find-all-matches)
  (:export #:replace-next
           #:replace-previous
           #:replace-all
           #:replace-match))

(in-package :gl-editor.core.replace.replace-engine)

;;; ------------------------------------------------------------
;;; IMPORTANT CONSTRAINT FOR REPLACE-NEXT
;;;
;;; Replace-Next MUST always:
;;;   1. Search for the next match *after* the given start offset.
;;;   2. Perform the replacement immediately.
;;;   3. Return a new cursor offset positioned *after* the replacement.
;;;
;;; Reason:
;;;   - After a replacement, the rope and flat offsets change.
;;;   - If the cursor stayed at the old position, the next search
;;;     could re-match the same text (especially when replacement
;;;     contains the pattern).
;;;   - If Replace-Next used a precomputed iterator, the iterator's
;;;     offsets would be invalid after mutation.
;;;
;;; Consequences of violating this rule:
;;;   - Replace-Next could get stuck in a loop (e.g., replacing "a"
;;;     with "aa" would re-match the inserted text).
;;;   - Replace-Next could skip matches or re-match the same span.
;;;   - Undo/Redo entries would no longer correspond to correct spans.
;;;   - Multi-line replacements would break cursor positioning.
;;;
;;; Therefore:
;;;   - ALWAYS search fresh for each Replace-Next call.
;;;   - NEVER use match-iterator for Replace-Next.
;;;   - ALWAYS move the cursor to (start-offset + length(replacement)).
;;;
;;; This ensures Replace-Next behaves like professional editors
;;; (VSCode, Sublime, Emacs) and remains mutation-safe.
;;; ------------------------------------------------------------

(defun replace-next (buffer pattern replacement
                     &key start case-sensitive whole-word regex)
  "Replace the next occurrence of PATTERN with REPLACEMENT.
Returns (values replaced-p new-cursor-offset)."

  ;; regex mode takes precedence
  (when regex
    (let ((m (regex-search buffer pattern (or start 0))))
      (if (null m)
          (values nil start)
          (let* ((s (match-start-offset m))
                 (e (match-end-offset m)))
            (buffer-set-flat-span buffer s e replacement)
            (values t (+ s (length replacement)))))))

  ;; literal search (default)
  (let ((m (search-forward buffer pattern
                           :start start
                           :case-sensitive case-sensitive
                           :whole-word whole-word)))
    (if (null m)
        (values nil start)
        (let* ((s (match-start-offset m))
               (e (match-end-offset m)))
          (buffer-set-flat-span buffer s e replacement)
          (values t (+ s (length replacement)))))))

(defun replace-previous (buffer pattern replacement
                     &key start case-sensitive whole-word regex)
  "Replace the next occurrence of PATTERN with REPLACEMENT.
Returns (values replaced-p new-cursor-offset)."

  ;; regex mode takes precedence
  (when regex
    (let ((m (regex-search buffer pattern (or start 0))))
      (if (null m)
          (values nil start)
          (let* ((s (match-end-offset m))
                 (e (match-start-offset m)))
            (buffer-set-flat-span buffer s e replacement)
            (values t (+ s (length replacement)))))))

  ;; literal search (default)
  (let ((m (search-backward buffer pattern
                           :start start
                           :case-sensitive case-sensitive
                           :whole-word whole-word)))
    (if (null m)
        (values nil start)
        (let* ((s (match-end-offset m))
               (e (match-start-offset m)))
          (buffer-set-flat-span buffer s e replacement)
          (values t (+ s (length replacement)))))))


;;; ------------------------------------------------------------
;;; IMPORTANT CONSTRAINT FOR REPLACE-ALL
;;;
;;; Replace-All MUST always replace matches from *highest* offset
;;; to *lowest* offset (i.e., sorted descending by start-offset).
;;;
;;; Reason:
;;;   - Each replacement mutates the rope and changes flat offsets.
;;;   - If replacements were done from low → high offsets, every
;;;     earlier mutation would shift the positions of later matches,
;;;     making their stored offsets invalid.
;;;
;;; Consequences of violating this rule:
;;;   - Replace-All would skip matches or replace wrong spans.
;;;   - Multi-line replacements would corrupt offsets.
;;;   - Undo/Redo entries would no longer correspond to correct spans.
;;;   - Whole-word and case-insensitive replacements would break.
;;;   - The line-index tree would desynchronize from the rope.
;;;
;;; Therefore:
;;;   - ALWAYS sort matches by descending start-offset.
;;;   - ALWAYS replace from back to front.
;;;   - NEVER use a forward iterator for Replace-All.
;;;
;;; This is the same constraint used in professional editors
;;; (VSCode, Sublime, Emacs, etc.) to ensure mutation-safe replace.
;;; ------------------------------------------------------------

(defun replace-all (buffer pattern replacement
                     &key case-sensitive whole-word regex)
  "Replace all occurrences of PATTERN with REPLACEMENT.
Returns the number of replacements performed."

  ;; regex mode takes precedence
  (when regex
    (let* ((matches (regex-find-all buffer pattern))
           (sorted (sort matches #'> :key #'match-start-offset))
           (count 0))
      (dolist (m sorted)
        (buffer-set-flat-span buffer
                              (match-start-offset m)
                              (match-end-offset m)
                              replacement)
        (incf count))
      (return-from replace-all count)))

  ;; literal search (default)
  (let* ((matches (find-all-matches
                   buffer pattern
                   :case-sensitive case-sensitive
                   :whole-word whole-word))
         (sorted (sort matches #'> :key #'match-start-offset))
         (count 0))
    (dolist (m sorted)
      (buffer-set-flat-span buffer
                            (match-start-offset m)
                            (match-end-offset m)
                            replacement)
      (incf count))
    count))

(defun replace-match (buffer match replacement)
  "Replace the text covered by MATCH with REPLACEMENT."
  (buffer-set-flat-span buffer
                        (match-start-offset match)
                        (match-end-offset match)
                        replacement))

