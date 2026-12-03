(in-package #:gl-editor.core.document)

(defstruct source-range
  start
  end)

(defstruct document-node
  range
  parent
  children)

(defun string->document-line (string)
  (let ((segments (list (make-text-segment :text "")))
        (scan-pos 0)
        (len (length string)))

    (loop
      ;; Find next @math{
      for start = (search "@math{"
                          string
                          :start2 scan-pos)

      do

      (cond

        ;; --------------------------------------------------
        ;; No more math expressions.
        ;; Emit remaining text and finish.
        ;; --------------------------------------------------
        ((null start)

         (when (< scan-pos len)
           (push
            (make-text-segment
             :text (subseq string scan-pos))
            segments))

         (return))

        ;; --------------------------------------------------
        ;; Found a math expression.
        ;; --------------------------------------------------
        (t

         ;; Emit preceding text.
         (when (< scan-pos start)
           (push
            (make-text-segment
             :text (subseq string scan-pos start))
            segments))

         (let* ((open-end (+ start (length "@math{")))
                (close    (position #\}
                                    string
                                    :start open-end)))

           ;; Incomplete math expression.
           (unless close

             ;; Treat remainder as text.
             (push
              (make-text-segment
               :text (subseq string start))
              segments)

             (return))

           ;; Complete math expression.
           (push
	    (make-segment-boundary :type :segment-boundary :boundary-kind :entry)
	    segments)

	    (push
            (make-math-segment
             :source (subseq string start
                             (1+ close))
             :ast    (subseq string open-end
                             close))
	    segments)

	    (push
	    (make-segment-boundary :type :segment-boundary :boundary-kind :exit)	    
            segments)

           ;; Continue searching after this math block.
           (setf scan-pos
                 (1+ close))))))

    (make-document-line
     :segments (nreverse segments))))


(defun document-line-text (line)
  (with-output-to-string (out)
    (dolist (seg (document-line-segments line))
      (when (typep seg 'text-segment)
        (write-string (text-segment-text seg) out)))))

(defun document-line-math (line)
  (with-output-to-string (out)
    (dolist (seg (document-line-segments line))
      (when (typep seg 'math-segment)
        (write-string (math-segment-ast seg) out)))))

(defun document-line-segment-count (line)
  (length (document-line-segments line)))
