(defpackage :gl-editor.core.math-engine.parser
  (:use :cl
        :gl-editor.core.math-engine.nodes)
  (:export
   :parse-math-inline
   :parse-math))

(in-package :gl-editor.core.math-engine.parser)

;; ------------------------------------------------------------
;; Tokenization (very minimal)
;; ------------------------------------------------------------

(defun %is-letter (ch)
  (and ch (alpha-char-p ch)))

(defun %is-digit (ch)
  (and ch (digit-char-p ch)))

(defun %is-ident-char (ch)
  (or (%is-letter ch)
      (%is-digit ch)))
      ;;(char= ch #\_)))

(defun %tokenize (string)
  (let ((len (length string))
        (i 0)
        (tokens '()))
    (labels ((peek ()
               (if (< i len) (char string i) nil))
             (advance ()
               (prog1 (peek) (incf i)))
             (emit (type value)
               (push (list type value) tokens)))
      (loop while (< i len) do
        (let ((ch (peek)))
          (cond
            ;; Whitespace: space, tab, newline, return
            ((member ch '(#\Space #\Tab #\Newline #\Return))
             (emit :whitespace (advance)))

            ((member ch '(#\+ #\- #\* #\= #\( #\) #\/ #\^ #\_))
             (emit :sym (advance)))

            ((%is-ident-char ch)
             (let ((start i))
               (loop while (and (< i len)
                                (%is-ident-char (char string i)))
                     do (incf i))
               (emit :ident (subseq string start i))))

            (t
             (emit :sym (advance))))))
      (nreverse tokens))))


;; ------------------------------------------------------------
;; Inline wrapper
;; ------------------------------------------------------------

(defun parse-math-inline (string)
  (make-math-ast :node (parse-math string)))

;; ------------------------------------------------------------
;; Recursive descent parser
;; ------------------------------------------------------------

(defun parse-math (string)
  (let* ((tokens (%tokenize string))
         (len (length tokens))
         (pos 0))

    (format t "~&TOKENS=~S~%" tokens)
    
    (labels
        ((peek () (if (< pos len) (nth pos tokens) nil))
         (advance () (prog1 (peek) (incf pos)))

         (match-sym (ch)
           (let ((tok (peek)))
             (and tok
                  (eq (first tok) :sym)
                  (char= (second tok) ch))))

         (match-ident ()
           (let ((tok (peek)))
             (and tok
                  (eq (first tok) :ident)
                  (second tok))))

         ;; ------------------------------------------------------------
         ;; parse-primary: identifiers, sqrt(...), sum(...), prod(...), int(...), (...)
         ;; ------------------------------------------------------------
         (parse-primary ()
           (cond
             ;; sqrt(expr)
             ((and (match-ident)
                   (string= (match-ident) "sqrt"))
              (advance)
              (unless (match-sym #\() (error "Expected '(' after sqrt"))
              (advance)
              (let ((inner (parse-expr)))
                (unless (match-sym #\)) (error "Expected ')' after sqrt"))
                (advance)
                (msqrt inner)))

             ;; sum(expr)
             ((and (match-ident)
                   (string= (match-ident) "sum"))
              (advance)
              (unless (match-sym #\() (error "Expected '(' after sum"))
              (advance)
              (let ((inner (parse-expr)))
                (unless (match-sym #\)) (error "Expected ')' after sum"))
                (advance)
                (mop #\∑)))

             ;; prod(expr)
             ((and (match-ident)
                   (string= (match-ident) "prod"))
              (advance)
              (unless (match-sym #\() (error "Expected '(' after prod"))
              (advance)
              (let ((inner (parse-expr)))
                (unless (match-sym #\)) (error "Expected ')' after prod"))
                (advance)
                (mop #\∏)))

             ;; int(expr)
             ((and (match-ident)
                   (string= (match-ident) "int"))
              (advance)
              (unless (match-sym #\() (error "Expected '(' after int"))
              (advance)
              (let ((inner (parse-expr)))
                (unless (match-sym #\)) (error "Expected ')' after int"))
                (advance)
                (mop #\∫)))

             ;; parenthesized
             ((match-sym #\()
              (advance)
              (let ((node (parse-expr)))
                (unless (match-sym #\)) (error "Expected ')'"))
                (advance)
                node))

             ;; identifier → math-row or single glyph
	     #|
             ((match-ident)
              (let* ((name (match-ident))
                     (glyphs (map 'list #'mg name)))
                (advance)
                (if (= (length glyphs) 1)
                    (first glyphs)
                    (mrow glyphs))))
	     |#

	     ((match-ident)
	      (let* ((name (match-ident))
		     (glyphs (map 'list #'mg name)))
		(advance)
		(if (= (length glyphs) 1)
		    (first glyphs)
		    (make-math-row :items glyphs))))

	     (t
              (error "Unexpected token in primary: ~A" (peek)))))

         ;; ------------------------------------------------------------
         ;; postfix: ^sup, _sub
         ;; ------------------------------------------------------------
         (parse-postfix ()
           (let ((base (parse-primary)))
             (loop
               (cond
                 ((match-sym #\^)
                  (advance)
                  (let ((sup (parse-primary)))
                    (setf base (msup base sup))))

                 ((match-sym #\_)
                  (advance)
                  (let ((sub (parse-primary)))
                    (setf base (msub base sub))))
		 
                 (t
                  (return base))))))

         ;; ------------------------------------------------------------
         ;; fraction: left / right
         ;; ------------------------------------------------------------
         (parse-factor ()
           (let ((left (parse-postfix)))
             (if (match-sym #\/)
                 (progn
                   (advance)
                   (let ((right (parse-postfix)))
                     (mfrac left right)))
                 left)
	     
	     ))

         ;; ------------------------------------------------------------
         ;; expression: sequence of factors separated by +/-
         ;; ------------------------------------------------------------	 
	 (parse-expr ()
	   (let ((nodes '()))
	     (loop while (peek) do
		   (let ((tok (peek)))
		     (cond
		       ;; Preserve whitespace
		       #|
		       ((eq (first tok) :whitespace)
			(advance)
			(push (mg (second tok)) nodes))
		       |#

		       ((eq (first tok) :whitespace)
			(let ((ch (second tok)))
			  (advance)
			  (cond
			    ((char= ch #\Newline)
			     (push (make-math-linebreak) nodes))
			    
			    ((char= ch #\Return)
			     (push (make-math-linebreak) nodes))
			    
			    (t
			     (push (mg ch) nodes)))))
		       
		       ;; Addition and subtraction
		       ((and (eq (first tok) :sym)
			     (member (second tok) '(#\+ #\-)))
			(push (mg (second (advance))) nodes))
		       
		       ;; Parse the next factor
		       (t
			(push (parse-factor) nodes)))))
	     
	     (let ((res (nreverse nodes)))
	       (if (= (length res) 1)
		   (first res)
		   (make-math-row :items res)))))
	 
	 )

      ;;(parse-expr)
      (let ((result (parse-expr)))
	(when (peek)
	  (error "Unexpected trailing token: ~S" (peek)))
	result)

      )))

