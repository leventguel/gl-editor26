;; layout.lisp

(defpackage :gl-editor.core.state-dependents.layout
  (:use :cl
        :gl-editor.core.config
        :gl-editor.core.buffer.buffer-core
        :gl-editor.core.nodes
        )

  ;; document
  (:import-from :gl-editor.core.document
                :boundary
                :make-boundary
                :boundary-type

                :internal-boundary
                :make-internal-boundary
                :internal-boundary-boundary-type
                :internal-boundary-kind
                :internal-boundary-owner
                :internal-boundary-target-node

                :document-line
                :make-document-line
                :document-line-segments

                :document-position
                :make-document-position
                :document-position-line
                :document-position-logical-column
                :document-position-anchor
                :document-position-kind

                :segment
                :make-segment
                :segment-type

                ;; segment-boundary
                #:segment-boundary
                #:make-segment-boundary
                #:segment-boundary-type

                ;; intra-segment-boundary
                #:intra-segment-boundary
                #:make-intra-segment-boundary
                #:intra-segment-boundary-type
                #:intra-segment-boundary-boundary-type
                #:intra-segment-boundary-kind
                #:intra-segment-boundary-owner
                #:intra-segment-boundary-target-node

                :text-segment
                :make-text-segment
                :text-segment-text

                :math-segment
                :make-math-segment
                :math-segment-source
                :math-segment-entry-boundary
                :math-segment-ast
                :math-segment-exit-boundary
                :math-segment-caret

                :segment-boundary
                :make-segment-boundary
                :segment-boundary-type

                :math-anchor
                :make-math-anchor
                :math-anchor-node
                :math-anchor-region
                :math-anchor-offset
                :math-anchor-role

                :string->document-line
                :document-line-text
                :document-line-math
                :document-line-segment-count
                )

  ;; glyph-atlas
  (:import-from :gl-editor.fonts.glyph-atlas
                :atlas
                :glyph-atlas-ascent
                :glyph-atlas-descent
                :glyph-atlas-char-width
                :glyph-atlas-line-height
                )

  ;; math-lines
  (:import-from :gl-editor.core.math-logic.math-lines
                :safe-math-layout
                :lookup-math-caret-site
                )

  ;; math-caret
  (:import-from :gl-editor.core.math-logic.math-caret
                   #:math-segment-layout
                   #:math-offset->site
                   #:math-offset->pixel-x
                   #:math-offset->pixel-y
                   #:pixel->math-offset
                   #:math-caret-y-positions
                   #:next-math-caret-y
                   #:caret-site-left
                   #:caret-site-right
                   #:caret-site-above
                   #:caret-site-below
                   #:find-nearest-site-in-region
                   )

  ;; math nodes
  (:import-from :gl-editor.core.math-engine.nodes
                :math-ast-node
                )

  ;; caret sites
  (:import-from :gl-editor.core.math-engine.caret-sites
                :math-caret
                :make-math-caret
                :math-caret-node
                :math-caret-offset
                :math-caret-pixel-x
                :math-caret-pixel-y
                :math-caret-site
                :make-math-caret-site
                :math-caret-site-offset
                :math-caret-site-pixel-x
                :math-caret-site-pixel-y
                :math-caret-site-region
                :math-caret-site-left
                :math-caret-site-right
                :math-caret-site-up
                :math-caret-site-down
                :translate-caret-sites
                :offset-caret-sites
                )

  ;; math layout
  (:import-from :gl-editor.core.math-engine.math-placement
                :math-layout-width
                :math-layout-ascent
                :math-layout-descent
                :math-layout-boxes
                :math-layout-caret-sites
                :math-box-x
                :math-box-y
                :math-box-char
                :math-box-width
                :math-box-height
                :math-box-baseline
                :math-box-kind
                :translate-boxes
                )

  ;; math-layout
  (:import-from :gl-editor.core.math-engine.math-layout
                :make-math-layout
                :layout-math-node
                )

  ;; math parser
  (:import-from :gl-editor.core.math-engine.parser
                :parse-math-inline
                )

  ;; editor-state
  (:import-from :gl-editor.core.editor.editor-state
                :editor-cursor-node
                :editor-cursor-x
                :editor-cursor-y
                :editor-visual-lines
                :editor-scroll-x
                :editor-scroll-y
                :editor-max-buffer-width
                :recompute-max-buffer-width
                )

  ;; visual-lines
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :visual-y->v-row
                :measure-segment-width
                :visible-line-end

                ;; row contributions
                :row-contribution
                :make-row-contribution
                :row-contribution-fragment-index
                :row-contribution-top
                :row-contribution-ascent
                :row-contribution-baseline
                :row-contribution-descent
                :row-contribution-bottom
                :row-contribution-kind
                :row-contribution-payload

                ;; visual row
                :visual-row
                :make-visual-row
                :visual-row-top
                :visual-row-ascent
                :visual-row-baseline
                :visual-row-descent
                :visual-row-bottom
                :visual-row-height
                :visual-row-fragment-indices
                :visual-row-contributions

                ;; fragment struct + accessors
                :visual-fragment
                :make-visual-fragment
                :visual-fragment-type
                :visual-fragment-v-row
                :visual-fragment-v-col-start
                :visual-fragment-v-col-end
                :visual-fragment-logical-line
                :visual-fragment-logical-start
                :visual-fragment-logical-end
                :visual-fragment-pos
                :visual-fragment-width
                :visual-fragment-frags-above
                :visual-fragment-frags-below
                :visual-fragment-baseline-offset
                :visual-fragment-segment

                ;; layout struct + accessors
                :visual-layout
                :make-visual-layout
                :visual-layout-fragments
                :visual-layout-rows
                :visual-layout-line->rows
                :visual-layout-display-map
                :visual-layout-default-char-width
                :visual-layout-default-line-height

                :logical->visual
                :build-visual-layout
                )

  ;; display-map
  (:import-from :gl-editor.core.state-dependents.display-map

                :+projection-identity+
                :display-map
                :make-display-map
                :display-map-entries

                :display-map-entry
                :make-display-map-entry

                :cursor-key
                :make-cursor-key
                :cursor-key-logical-pos
                :cursor-key-source-pos
                :cursor-key=
                :cursor-key<
                :cursor-key>

                :source->logical
                :source->display

                :make-identity-map-entry
                :dump-display-map-entry
                )

  (:export
   :select-fragment-for-cursor
   :fragments-at-position
   :fragment-caret-offset-x
   :fragment-caret-offset-y
   :layout-buffer
   ))

(in-package :gl-editor.core.state-dependents.layout)

;; helpers


;; layout

(defun visual-row-render-top (row)
  (- (visual-row-baseline row)
     (visual-row-ascent row)))


(defun visual-row-render-bottom (row)
  (+ (visual-row-baseline row)
     (visual-row-descent row)))


(defun visual-row-render-height (row)
  (visual-row-height row))


(defun select-fragment-for-cursor
    (candidates)

  (or

   #|
   ;; segment boundary
   (find-if
    (lambda (frag)
      (typep
       (visual-fragment-segment frag)
       'segment-boundary))
    candidates)
   |#

   ;; text
   (find-if
    (lambda (frag)
       (typep
        (visual-fragment-segment frag)
        'text-segment))
    candidates)

   ;; math
   (find-if
    (lambda (frag)
      (typep
       (visual-fragment-segment frag)
       'math-segment))
    candidates)

   )

  )

(defun fragments-at-position (frags logical-line logical-col)
  (let ((result nil))

    (loop for frag across frags
          do

          (when (and (= logical-line
                        (visual-fragment-logical-line frag))

                     ;; normal ownership
                     (or

                      (and (>= logical-col
                               (visual-fragment-logical-start frag))
                           (<= logical-col
                              (visual-fragment-logical-end frag)))


                      ;; zero width fragments
                      (and (= logical-col
                                   (visual-fragment-logical-start frag))
                           (= (visual-fragment-logical-start frag)
                                   (visual-fragment-logical-end frag)))))

            (push frag result)))

    (nreverse result)))

(defun fragment-caret-offset-x (frag logical-col char-width atlas)

  (let ((segment (visual-fragment-segment frag)))
    (typecase segment
      ;; --------------------------------------------------
      ;; TEXT
      ;; --------------------------------------------------

      (boundary
       0)

      (segment-boundary
       0)

      (intra-segment-boundary
       0)

      (text-segment
       (progn

         (format t
                 "~&TEXT CARET logical=~A frag-start=~A local=~A~%"
                 logical-col
                 (visual-fragment-logical-start frag)
                 (- logical-col
                    (visual-fragment-logical-start frag)))

       (* (max 0
               (- logical-col
                  (visual-fragment-logical-start frag)))
          char-width)))

      ;; --------------------------------------------------
      ;; MATH
      ;; temporary
      ;;
      ;; For now place the caret at the start of the
      ;; rendered math fragment instead of pretending
      ;; logical positions map to char-width cells.
      ;; --------------------------------------------------

      (math-segment
       (let* ((buffer-offset
               (- logical-col
                  (visual-fragment-logical-start frag)))

              (math-offset
               buffer-offset)

              (ast
               (math-segment-ast segment))

              (layout
               (safe-math-layout ast atlas))

              (math-ascent
               (math-layout-ascent layout))

              (math-descent
               (math-layout-descent layout))

              (math-width
               (math-layout-width layout))

              (width
              ;;(visual-fragment-width frag))
              math-width)

              (math-height
               (+ math-ascent
                  math-descent))

              ;; Convert baseline-zero math coordinates into
              ;; top-left-relative node coordinates.
              (boxes
               (translate-boxes
                (math-layout-boxes layout)
                0
                math-ascent))

              ;; The math node's origin is its top edge.
              ;; Its local baseline is math-ascent pixels below it.
              (site
               (lookup-math-caret-site
                layout
                math-offset)))

         (format t
                 "~%******** MATH CURSOR ********~%")
         (format t
                 "~&logical-col=~A buffer-offset=~A math-offset=~A~%"
                 logical-col
                 buffer-offset
                 math-offset)

         (format t "~&CARET OFFSET=~A~%" math-offset)

         (loop for s in (math-layout-caret-sites layout)
               do
               (format t
                       "~&SITE offset=~A x=~A y=~A~%"
                       (math-caret-site-offset s)
                       (math-caret-site-pixel-x s)
                       (math-caret-site-pixel-y s))
               (format t
                       "~%SOURCE: ~A AST: ~A~%"
                       (math-segment-source segment)
                       (math-segment-ast segment)
               ))

         (format t "~&CHOSEN SITE=~S~%" site)

         (if site
             (math-caret-site-pixel-x site)
             0
             ;;(visual-fragment-logical-end frag)
             )))

      (t
       0
       ;;(visual-fragment-logical-end frag)
       ))))

(defun fragment-caret-offset-y (frag logical-col atlas)
  (let ((segment (visual-fragment-segment frag)))
    (typecase segment

      (boundary
       0)

      (segment-boundary
       0)

      (intra-segment-boundary
       0)

      (text-segment
      0)

      (math-segment
       (let* ((buffer-offset
                (- logical-col
                   (visual-fragment-logical-start frag)))

              (math-offset
               buffer-offset)

              (layout
                (safe-math-layout
                 (math-segment-ast segment)
                 atlas))

              (site
                (lookup-math-caret-site
                 layout
                 math-offset)))

         (if site
             (math-caret-site-pixel-y site)
             0)))

      (t
       0))))

(defun layout-buffer (editor buffer char-width line-height viewport-width atlas)
  "Build visual layout for BUFFER, store it in EDITOR, and return render nodes.


Layout is performed in content space.  Viewport and scroll transforms are
applied later by the renderer.


Text nodes continue to use the editor's existing baseline convention.
Math nodes, however, are laid out locally with their top-left corner as
the node origin.  Their math boxes therefore do not contain an additional
absolute document-space translation."


  ;; ------------------------------------------------------------
  ;; 1. Build the visual fragment layout
  ;; ------------------------------------------------------------


  (recompute-max-buffer-width editor)

  (let* ((layout
          (build-visual-layout
           buffer
           char-width
           line-height
           viewport-width
           editor
           atlas))

         (frags
          (visual-layout-fragments layout))

         (nodes
          (make-array 0
                      :adjustable t
                      :fill-pointer 0))

         (cursor
          (editor-cursor-node editor)))

    ;; ============================================================
    ;; 4. Third pass
    ;;
    ;; Convert visual fragments into render nodes.
    ;; ============================================================

    ;; Third pass A
    ;; 4a
    (let ((line-table (make-hash-table))
          (rows       (visual-layout-rows layout)))

      ;; create one line per visual row
      (maphash
       (lambda (v-row row)

         ;; renderer-space conversion
         ;; screen-row-top
         ;; =
         ;; (row-baseline - row-ascent)

         (setf (gethash v-row line-table)
               (make-line-node
                (visual-row-render-top row)
                (visual-row-render-height row))))

       rows)

      (loop for frag across frags do

            (let* ((v-row
                    (visual-fragment-v-row frag))

                   (v-col
                    (visual-fragment-v-col-start frag))

                   (segment
                    (visual-fragment-segment frag))

                   ;; logical or
                   ;; Pixel position of the inline fragment.
                   (pos
                    ;;(* v-col char-width))
                    (visual-fragment-pos frag))

                   (row
                    (gethash
                     v-row
                     (visual-layout-rows layout)))

                   (row-top
                    (visual-row-top row))

                   (row-height
                    (visual-row-height row))

                   (row-baseline
                    (visual-row-baseline row))

                   (line-node
                    (gethash v-row line-table)))

              (format t
                      "~&ROW ~A top=~A baseline=~A bottom=~A height=~A ascent=~A descent=~A~%"
                      v-row
                      (visual-row-top row)
                      (visual-row-baseline row)
                      (visual-row-bottom row)
                      (visual-row-height row)
                      (visual-row-ascent row)
                      (visual-row-descent row))

              ;; Keep the existing behaviour for now: one line node per
              ;; fragment.  We can clean this up separately after the
              ;; inline layout is working.

              (vector-push-extend
               line-node
               nodes)

              (when segment
                (typecase segment

                  ;; ====================================================
                  ;; MATH
                  ;; ====================================================
                  (math-segment

                   (let* ((ast
                           (math-segment-ast segment))

                          ;; --------------------------------------------------------
                          ;; Layout the math exactly once.
                          ;;
                          ;; The layout is measured around a baseline of zero.
                          ;; We then translate those already-computed boxes into
                          ;; coordinates local to the math node.
                          ;; --------------------------------------------------------

                          (metrics
                           (safe-math-layout ast atlas))

                          (math-ascent
                           (math-layout-ascent metrics))

                          (math-descent
                           (math-layout-descent metrics))

                          (math-width
                           (math-layout-width metrics))

                          (math-height
                           (+ math-ascent
                              math-descent))

                          ;; Convert baseline-zero math coordinates into
                          ;; top-left-relative node coordinates.

                          (boxes
                           (translate-boxes
                            (math-layout-boxes metrics)
                            0
                            math-ascent))

                          ;; The math node's origin is its top edge.
                          ;; Its local baseline is math-ascent pixels below it.
                          (math-y
                           (- row-baseline
                              math-ascent))

                          (math-node
                           (make-math-node
                            pos
                            math-y
                            math-width
                            math-height
                            boxes)))

                     #|
                     (format t "~&ABOUT TO BUILD NODE~%")
                     (format t "~&math-width=~A~%" math-width)
                     (format t "~&math-height=~A~%" math-height)
                     (format t "~&boxes-count=~A~%"
                             (length boxes))
                     (format t "~&boxes=~S~%" boxes)

                     (format t "~&RAW METRIC BOXES=~A~%"
                             (length (math-layout-boxes metrics)))

                     (format t "~&TRANSLATED BOXES=~A~%"
                             (length boxes))

                     (format t
                             "~&MATH NODE: x=~A y=~A width=~A height=~A~%"
                             pos
                             math-y
                             math-width
                             math-height)


                     (format t
                             "~&MATH BOXES: width=~A ascent=~A descent=~A~%"
                             math-width
                             math-ascent
                             math-descent)


                     (loop for box in boxes do
                           (format t
                                   "    box kind=~S char=~S x=~A y=~A w=~A h=~A baseline=~A~%"
                                   (math-box-kind box)
                                   (math-box-char box)
                                   (math-box-x box)
                                   (math-box-y box)
                                   (math-box-width box)
                                   (math-box-height box)
                                   (math-box-baseline box)))

                     (loop for box in boxes do

                           (let ((region
                                  (cond
                                    ((null (math-box-char box))
                                     :fraction-bar)

                                    ((< (math-box-y box)
                                        (math-box-baseline box))
                                     :numerator)

                                    (t
                                     :denominator))))

                             (format t
                                     "    box kind=~S char=~S region=~S x=~A y=~A w=~A h=~A baseline=~A~%"
                                     (math-box-kind box)
                                     (math-box-char box)
                                     region
                                     (math-box-x box)
                                     (math-box-y box)
                                     (math-box-width box)
                                     (math-box-height box)
                                     (math-box-baseline box))))
                     |#
                     (vector-push-extend
                      math-node
                      (node-children line-node))))

                  ;; ====================================================
                  ;; TEXT
                  ;; ====================================================
                  (text-segment

                   (let* ((text
                           (text-segment-text segment))

                          (width
                           ;;(* (length text) char-width))
                           (visual-fragment-width frag))

                          ;; Preserve the current text-node convention:
                          ;; text node Y is the row baseline.
                          (text-node
                           (make-text-node
                            pos
                            row-baseline
                            width
                            row-height
                            text)))

                     (format t "~&TEXT NODE: x=~A width=~A text=~S~%"
                             pos
                             (visual-fragment-width frag)
                             text)

                     (vector-push-extend
                      text-node
                      (node-children line-node)))))))))

    ;; ============================================================
    ;; 5. Cursor
    ;; ============================================================
    (multiple-value-bind
          (vx vy)
        (logical->visual
         editor
         (editor-cursor-y editor)
         (editor-cursor-x editor))

      (let* ((display-map
              (visual-layout-display-map layout))

             (logical-line
              (editor-cursor-y editor))

             (logical-col
              (editor-cursor-x editor))

             (source-col
              (editor-cursor-x editor))

             (projected-col
              (source->display
               display-map
               source-col))

             (candidates
              (fragments-at-position
               frags
               logical-line
               logical-col))

             (frag
              (select-fragment-for-cursor
               candidates))

             (row
              (gethash
               vy
               (visual-layout-rows layout)))


             (row-top
              (visual-row-render-top row))


             (row-height
              (visual-row-render-height row))

             (end (visible-line-end editor
                                    logical-line))

             (cx
              (if frag
                  (+ (visual-fragment-pos frag)
                     (fragment-caret-offset-x
                      frag
                      logical-col
                      char-width
                      atlas))
                  end))

             (cy
              (if frag
                  (+ row-top
                     (fragment-caret-offset-y
                      frag
                      logical-col
                      atlas))
                  end)))

        (format t
                "~&LAYOUT CURSOR-BEFORE logical=(~A,~A) visual=(~A,~A)~%"
                logical-line source-col vx vy)

        (format t "~&LAYOUT CURSOR-BEFORE: frag:~A cx:~A cy:~A row-top:~A~%"
                frag cx cy row-top)


        (loop for f across frags
              do (format t
                         "~&  frag-before logical=[~A,~A] pos=~A width=~A f=~S~%"
                         (visual-fragment-logical-start f)
                         (visual-fragment-logical-end f)
                         (visual-fragment-pos f)
                         (visual-fragment-width f)
                         f))

        (if (and frag
                 (typep (visual-fragment-segment frag)
                        'math-segment))

            (setf

             (node-x cursor)
              (+ (visual-fragment-pos frag)
                 (fragment-caret-offset-x
                  frag
                  logical-col
                  char-width
                  atlas))

             (node-y cursor)
             (+ row-top
                (fragment-caret-offset-y
                 frag
                 logical-col
                 atlas))

             (node-height cursor) (round (glyph-atlas-line-height atlas)))

            (setf (node-y cursor) row-top
                  (node-height cursor) row-height)
            )

        (setf
         (node-x cursor) cx
         ;;(node-y cursor) row-top
         (node-y cursor) cy
         (node-width cursor) char-width)
         ;;(node-height cursor) row-height)
        (format t
                "~&LAYOUT CURSOR-AFTER logical=(~A,~A) visual=(~A,~A)~%"
                logical-line source-col vx vy)

        (when frag
        (format t "~&LAYOUT CURSOR-AFTER: frag:~A cx:~A cy:~A row-top:~A~%"
                frag cx cy row-top))


        (loop for f across frags
              do (format t
                         "~&  frag-after logical=[~A,~A] pos=~A width=~A f=~S~%"
                         (visual-fragment-logical-start f)
                         (visual-fragment-logical-end f)
                         (visual-fragment-pos f)
                         (visual-fragment-width f)
                         f))

        (format t "~&CANDIDATES:~%")

        (loop for f in candidates
              do
              (format t
                      "~&  ~A [~A,~A]~%"
                      (type-of
                       (visual-fragment-segment f))
                      (visual-fragment-logical-start f)
                      (visual-fragment-logical-end f)))

        (vector-push-extend
         cursor
         nodes)))

    ;; Return render nodes.
    nodes))


;; movement.lisp

(defpackage :gl-editor.commands.movement
  (:use :cl
        :gl-editor.core.config
        :gl-editor.fonts.glyph-atlas
        )

  ;; buffer-core
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count
                )

  ;; document
  (:import-from :gl-editor.core.document
                :boundary
                :make-boundary
                :boundary-type

                :internal-boundary
                :make-internal-boundary
                :internal-boundary-boundary-type
                :internal-boundary-kind
                :internal-boundary-owner
                :internal-boundary-target-node

                :document-line
                :make-document-line
                :document-line-segments

                :document-position
                :make-document-position
                :document-position-line
                :document-position-logical-column
                :document-position-anchor
                :document-position-kind

                :segment
                :make-segment
                :segment-type

                ;; segment-boundary
                #:segment-boundary
                #:make-segment-boundary
                #:segment-boundary-type

                ;; intra-segment-boundary
                #:intra-segment-boundary
                #:make-intra-segment-boundary
                #:intra-segment-boundary-type
                #:intra-segment-boundary-boundary-type
                #:intra-segment-boundary-kind
                #:intra-segment-boundary-owner
                #:intra-segment-boundary-target-node

                :text-segment
                :make-text-segment
                :text-segment-text

                :math-segment
                :make-math-segment
                :math-segment-source
                :math-segment-entry-boundary
                :math-segment-ast
                :math-segment-exit-boundary
                :math-segment-caret

                :segment-boundary
                :make-segment-boundary
                :segment-boundary-type

                :math-anchor
                :make-math-anchor
                :math-anchor-node
                :math-anchor-region
                :math-anchor-offset
                :math-anchor-role
                :string->document-line
                :document-line-text
                :document-line-math
                :document-line-segment-count
                )

  ;; editor-state
  (:import-from :gl-editor.core.editor.editor-state
                :editor-selection-mode
                :editor-wrap-mode
                :editor-buffer
                :editor-cursor-x
                :editor-cursor-y
                :editor-goal-column
                :editor-cursor-mode
                :editor-cursor-geom
                :editor-cursor-mutation
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-visual-lines
                :editor-viewport
                :editor-viewport-width
                :editor-viewport-height
                :editor-canonical-selection
                )

  ;; display map
  (:import-from :gl-editor.core.state-dependents.display-map

                :+projection-identity+
                :display-map
                :make-display-map
                :display-map-entries

                :display-map-entry
                :make-display-map-entry

                :cursor-key
                :make-cursor-key
                :cursor-key-logical-pos
                :cursor-key-source-pos
                :cursor-key=
                :cursor-key<
                :cursor-key>

                :source->logical
                :source->display
                :logical->display

                :make-identity-map-entry
                :dump-display-map-entry
                )

  ;; math-placement
  (:import-from :gl-editor.core.math-engine.math-placement
                :make-math-layout
                :math-layout-width
                :math-layout-ascent
                :math-layout-descent
                :math-layout-boxes
                :math-layout-boundaries
                :math-layout-anchors
                :math-layout-caret-sites
                )

  ;; caret sites
  (:import-from :gl-editor.core.math-engine.caret-sites
                :math-caret
                :make-math-caret
                :math-caret-node
                :math-caret-kind
                :math-caret-offset
                :math-caret-boundary
                :math-caret-pixel-x
                :math-caret-pixel-y
                :math-caret-site
                :make-math-caret-site
                :math-caret-site-offset
                :math-caret-site-pixel-x
                :math-caret-site-pixel-y
                :math-caret-site-region
                :math-caret-site-left
                :math-caret-site-right
                :math-caret-site-up
                :math-caret-site-down
                :translate-caret-sites
                :offset-caret-sites
                )

  ;; math-lines
  (:import-from :gl-editor.core.math-logic.math-lines
                :ensure-math-segment
                :safe-math-layout
                :measure-math-segment-width
                :lookup-math-caret-site
                )

  ;; math-caret
  (:import-from :gl-editor.core.math-logic.math-caret
                :math-segment-layout
                :math-offset->site
                :layout-offset->site
                :math-offset->pixel-x
                :math-offset->pixel-y
                :pixel->math-offset
                :math-caret-y-positions
                :next-math-caret-y
                :caret-site-left
                :caret-site-right
                :caret-site-above
                :caret-site-below
                :find-nearest-site-in-region
                )

  ;; visual-lines
  (:import-from :gl-editor.core.state-dependents.visual-lines

                :measure-segment-width
                :visible-line-end

                :visual-layout-display-map

                :visual-row-fragment-indices
                :visual-layout-fragments
                :visual-layout-default-line-height
                :visual-layout-rows
                :visual-layout-total-rows
                :visual-fragment-type
                :visual-fragment-pos
                :visual-fragment-width
                :visual-fragment-v-col-start
                :visual-fragment-v-col-end
                :visual-fragment-segment
                :visual-fragment-logical-line
                :visual-fragment-logical-start
                :visual-fragment-logical-end
                :logical->visual
                :visual->logical
                :find-fragment-in-row
                :prev-fragment-in-row
                :next-fragment-in-row
                :pixel-x->logical
                :pixel-y->logical
                )

  ;; layout
  (:import-from :gl-editor.core.state-dependents.layout
                :fragments-at-position
                :select-fragment-for-cursor)

  ;; cursor-state
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :cursor-pixel-x
                :cursor-pixel-y
                :sync-cursor-state
                )

  ;; canonical
  (:import-from :gl-editor.canonical.canonical
                :canonical-selection
                :canonical-selection-active-p
                :canonical-selection-logical-start
                :canonical-selection-logical-end
                )

  ;; selection
  (:import-from :gl-editor.selection.selection
                :sync-editor->canonical
                :sync-canonical->editor
                )

  ;; canonical-helpers
  (:import-from :gl-editor.canonical-helpers.canonical-helpers
                :%set-logical-cursor-canonical
                )

  (:export :%backward-pos
           :%forward-pos
           :move-left
           :move-right
           :move-up
           :move-down
           :page-up
           :page-down
           :move-word-left
           :move-word-right
           ))

(in-package :gl-editor.commands.movement)

;;; ------------------------------------------------------------
;;; Math navigation helpers
;;; ------------------------------------------------------------

(defun cursor-logical-x (editor)
  (source->logical
   (visual-layout-display-map
    (editor-visual-lines editor))
   (editor-cursor-x editor)))

(defun enter-math-from-left
    (editor frag)

  (let* ((segment (visual-fragment-segment frag))

         (layout
          (when (typep segment 'math-segment)
            (math-segment-layout
             segment
             *atlas*)))

         (site
          (layout-offset->site
           ;;segment
           layout
           0))

         )

    ;;(format t "~&LAYOUT: ~A" layout)

    (when site
      (format t "~&SETTING CURSOR~%")
      (%set-logical-cursor-canonical
       editor
       (+ (visual-fragment-logical-start frag)
          (math-caret-site-offset site))
       (editor-cursor-y editor))
      t)))

(defun enter-math-from-right
    (editor frag)

  (let* ((segment (visual-fragment-segment frag))
         (layout
          (math-segment-layout
           segment
           *atlas*))

         (sites
          (math-layout-caret-sites layout))

         (site
          (when (> (length sites) 0)
            (aref sites (1- (length sites))))))

    (when site
      (%set-logical-cursor-canonical
       editor
       (- (visual-fragment-logical-end frag)
          (math-caret-site-offset site))
       (editor-cursor-y editor))
      t)))

(defun exit-math-to-left
    (editor frag)

  (%set-logical-cursor-canonical
   editor
   (visual-fragment-logical-start frag)
   (editor-cursor-y editor))

  t)

(defun exit-math-to-right
    (editor frag)

  (%set-logical-cursor-canonical
   editor
   (visual-fragment-logical-end frag)
   (editor-cursor-y editor))

  t)

(defun find-fragment-candidate-of-type
    (candidates type)

  (find-if
   (lambda (f)
     (typep
      (visual-fragment-type f)
      type))
   candidates))

(defun find-segment-candidate-of-type
    (candidates type)

  (find-if
   (lambda (f)
     (typep
      (visual-fragment-segment f)
      type))
   candidates))

(defun boundary-fragment-p (frag)
  (typep (visual-fragment-segment frag)
         'boundary))

(defun boundary-segment-p (frag)
  (typep (visual-fragment-segment frag)
         'intra-segment-boundary))

(defun content-fragment-p (frag)
  (not (boundary-fragment-p frag)))

(defun math-fragment-p (frag)
  (typep (visual-fragment-segment frag)
         'math-segment))

(defun transition-left-target (candidates)

  (or

   (find-if
    (lambda (frag)
      (not (typep
            (visual-fragment-segment frag)
            'segment-boundary)))
    candidates)

   (find-if
    (lambda (frag)
      (not (typep
            (visual-fragment-segment frag)
            'intra-segment-boundary)))
    candidates)

   ))

(defun transition-right-target (candidates)

  (or

   (find-if
    (lambda (frag)
      (not (typep
            (visual-fragment-segment frag)
            'segment-boundary)))
    candidates)

   (find-if
    (lambda (frag)
      (not (typep
            (visual-fragment-segment frag)
            'intra-segment-boundary)))
    candidates)

   ))

;;; ------------------------------------------------------------
;;; Generic helpers
;;; ------------------------------------------------------------

(defun %line-length (buffer line)
  (if (and (>= line 0) (< line (buffer-line-count buffer)))
      (length (buffer-line buffer line))
      0))

;;; ------------------------------------------------------------
;;; Vertical patch helpers
;;; ------------------------------------------------------------

(defun %in-vertical-patch-p (editor)
  "Return T if cursor is inside the vertical patch geometry."
  (let ((col (editor-vertical-col editor))
        (y0  (editor-vertical-start-line editor))
        (y1  (editor-vertical-end-line editor))
        (cx  (editor-cursor-x editor))
        (cy  (editor-cursor-y editor)))
    (and col y0 y1
         (= cx col)
         (>= cy y0)
         (<= cy y1))))

(defun %exit-vertical-geometry-if-needed (editor)
  (unless (%in-vertical-patch-p editor)
    ;; leave vertical cursor geometry
    (setf (editor-cursor-geom editor) :horizontal)))

;; leave vertical selection mode
;;(when (eq (editor-selection-mode editor) :vertical)
;;  (setf (editor-selection-mode editor) (editor-selection-mode editor)))

;; clear vertical geometry
;;(setf (editor-vertical-col editor) nil
;;      (editor-vertical-start-line editor) nil
;;      (editor-vertical-end-line editor) nil)))

;;; ------------------------------------------------------------
;;; Pure logical movement (horizontal + vertical)
;;; ------------------------------------------------------------

;; Now with transition to the canonical

(defun math-left
    (segment offset atlas)

  (let* ((layout
          (math-segment-layout
           segment
           atlas))

         (site
          (layout-offset->site
           layout
           offset)))

    (when site
      (let ((next-site
             (caret-site-left
              layout
              site)))

        (format t "~&MATH-LEFT offset = ~A~%" offset)
        (format t "~&MATH-LEFT-SITE = ~S~%" site)
        (format t "~&MATH-LEFT-NEXT = ~S~%" next-site)

        (and next-site next-site)
        ))))

(defun move-left (editor)
  ;;(error "MOVE-LEFT")
  (format t "~&MOVE-LEFT CALLED~%")

  (format t
          "~&MOVE-LEFT ENTRY cursor=(~A,~A)~%"
          (editor-cursor-x editor)
          (editor-cursor-y editor))

  (multiple-value-bind
        (vx vy)
      (logical->visual
       editor
       (editor-cursor-y editor)
       (editor-cursor-x editor))

    (let* ((layout      (editor-visual-lines editor))
           (frags       (visual-layout-fragments layout))
           (display-map (visual-layout-display-map layout))
           (rows        (visual-layout-rows layout))
           (total-rows  (visual-layout-total-rows layout))
           (cur-vy      (min vy (max 0 (1- total-rows))))

           (candidates
            (fragments-at-position
             frags
             (editor-cursor-y editor)
             (source->display
              display-map
              (editor-cursor-x editor)) ))

           (frag
            (select-fragment-for-cursor
             candidates))

           (fragment-boundary
            (find-fragment-candidate-of-type
             candidates
             'boundary))

           (segment-boundary
            (find-segment-candidate-of-type
             candidates
             'segment-boundary))

           (math-frag
            (find-segment-candidate-of-type
             candidates
             'math-segment))

           )

      ;; then
      ;; VISUAL LEFT (wrap-mode ON, cross visual rows)
      (labels ((continue-left ()
                 (let ((target-x   (cursor-pixel-x
                                    editor
                                    (editor-cursor-y editor)
                                    (editor-cursor-x editor)))
                       new-vx
                       new-vy)

                   (when frag

                     (let ((segment    (visual-fragment-segment frag)))

                       (when (and segment (typep segment 'math-segment))

                         (let* ((math-offset
                                 (- (editor-cursor-x editor)
                                    (visual-fragment-logical-start frag)))

                                (new-offset
                                 (math-left
                                  segment
                                  math-offset
                                  *atlas*)))

                           (when (and new-offset (typep new-offset 'math-caret-site))

                             (let ((logical-col
                                    (+ (visual-fragment-logical-start frag)
                                       (math-caret-site-offset new-offset))))

                               (%set-logical-cursor-canonical
                                editor
                                logical-col
                                (editor-cursor-y editor))

                               (return-from move-left t)))

                           ;; continue on the left candidate
                           (format t "~&candidates after math in move-left: ~A~%" (list candidates))
                           (setf frag (first candidates))

                           )))

                     (cond
                       ;; normal left within row
                       ((> vx 0)
                        (setf new-vx (1- vx)
                              new-vy cur-vy))
                       ;; at column 0 → go to previous visual row if possible
                       ((> cur-vy 0)
                        (let* ((prev-vy   (1- cur-vy))
                               (row (gethash prev-vy rows))
                               (row-frags (and row (visual-row-fragment-indices row))))
                          (if (and row-frags (> (length row-frags) 0))
                              (let* ((last-frag-index (aref row-frags (1- (length row-frags))))
                                     ;;(last-frag-index (aref row-frags (length row-frags)))
                                     (last-frag       (aref (visual-layout-fragments layout)
                                                            last-frag-index))
                                     ;; last visual column inside that fragment
                                     (last-col        (1- (visual-fragment-v-col-end last-frag)))
                                     ;;(last-col        (visual-fragment-v-col-end last-frag))
                                     )
                                (setf new-vy prev-vy
                                      new-vx last-col))
                              ;; no fragments → stay where we are
                              (setf new-vy cur-vy
                                    new-vx vx))))
                       ;; top-left of buffer → stay
                       (t
                        (setf new-vx vx
                              new-vy cur-vy)))

                     (multiple-value-bind (lx ly)
                         (visual->logical editor new-vy new-vx)
                       ;;(visual->logical editor new-vy new-vx)
                       ;;(pixel-x->logical editor new-vy target-x)
                       ;;(%set-logical-cursor editor lx ly))))
                       (%set-logical-cursor-canonical editor lx ly)))))

               (continue-logical-left ()
                 ;; else
                 ;; LOGICAL LEFT (wrap-mode OFF)
                 (let* ((buf (editor-buffer editor))
                        (lx  (editor-cursor-x editor))
                        (ly  (editor-cursor-y editor)))
                   (cond
                     ((> lx 0)
                      (%set-logical-cursor-canonical editor (1- lx) ly))
                     ((> ly 0)
                      (let ((prev-len (%line-length buf (1- ly))))
                        (%set-logical-cursor-canonical editor prev-len (1- ly))))
                     (t
                      (%set-logical-cursor-canonical editor lx ly))))
                 ))

        (format t "~&MOVE-LEFT col=~A~%"
                (editor-cursor-x editor))

        (unless frag
          (format t "~&NO FRAGMENT VX=~A VY=~A~%" vx vy)
          (return-from move-left nil))

        (format t "~&MOVE CANDIDATES:~%")

        (loop for f in candidates
              do
              (format t
                      "  ~A [~A,~A]~%"
                      (type-of
                       (visual-fragment-segment f))
                      (visual-fragment-logical-start f)
                      (visual-fragment-logical-end f)))

        (format t "~&ENTER-MATH-BLOCK~%")

        (when frag

          (let ((segment    (visual-fragment-segment frag)))

            (when (and segment (typep segment 'math-segment))

              (let* ((math-offset
                      (- (editor-cursor-x editor)
                         (visual-fragment-logical-start frag)))

                     (new-offset
                      (math-left
                       segment
                       math-offset
                       *atlas*)))

                (when (and new-offset (typep new-offset 'math-caret-site))

                  (let ((logical-col
                         (+ (visual-fragment-logical-start frag)
                            (math-caret-site-offset new-offset))))

                    (format t "~&logical-col=~A~%" logical-col)

                    (%set-logical-cursor-canonical
                     editor
                     logical-col
                     (editor-cursor-y editor) :update-goal t)

                    (return-from move-left t)))

                )))

          (if (editor-wrap-mode editor)
              (continue-left)
              (continue-logical-left))

          (setf (editor-cursor-mutation editor) :move-left)
          (%exit-vertical-geometry-if-needed editor)

          (format t
                  "~&MOVE-LEFT EXIT cursor=(~A,~A)~%"
                  (editor-cursor-x editor)
                  (editor-cursor-y editor))

          )))))

(defun math-right
    (segment offset atlas)

  (let* ((layout
          (math-segment-layout
           segment
           atlas))

         (site
          (layout-offset->site
           layout
           offset)))

    (when site
      (let ((next-site
             (caret-site-right
              layout
              site)))

        (format t "~&MATH-RIGHT offset = ~A~%" offset)
        (format t "~&MATH-RIGHT-SITE = ~S~%" site)
        (format t "~&MATH-RIGHT-NEXT = ~S~%" next-site)

        (and next-site next-site)
        ))))

(defun move-right (editor)
  ;;(error "MOVE-RIGHT")
  (format t "~&MOVE-RIGHT CALLED~%")

  (format t
          "~&MOVE-RIGHT ENTRY cursor=(~A,~A)~%"
          (editor-cursor-x editor)
          (editor-cursor-y editor))

  (multiple-value-bind (vx vy)
      (logical->visual editor
                       (editor-cursor-y editor)
                       (editor-cursor-x editor))

    (let* ((layout      (editor-visual-lines editor))
           (frags       (visual-layout-fragments layout))
           (display-map (visual-layout-display-map layout))
           (rows        (visual-layout-rows layout))
           (total-rows  (visual-layout-total-rows layout))
           (cur-vy      (min vy (max 0 (1- total-rows))))
           (next-vy     (1+ cur-vy))

           (candidates
            (fragments-at-position
             frags
             (editor-cursor-y editor)
             (editor-cursor-x editor)))

           (frag
            (select-fragment-for-cursor
             candidates))

           (fragment-boundary
            (find-fragment-candidate-of-type
             candidates
             'boundary))

           (segment-boundary
            (find-segment-candidate-of-type
             candidates
             'segment-boundary))

           (math-frag
            (find-segment-candidate-of-type
             candidates
             'math-segment))

           (row  (gethash next-vy rows))
           (row-frags (and row
                           (visual-row-fragment-indices row)))
           )


      (format t "~&SELECTED-FRAG = ~A~%"
              (type-of
               (visual-fragment-segment frag)))

      ;; then
      ;; VISUAL LEFT (wrap-mode ON, cross visual rows)

      (labels ((continue-right ()
                 (let ((target-x   (cursor-pixel-x
                                    editor
                                    (editor-cursor-y editor)
                                    (editor-cursor-x editor)))
                       new-vx
                       new-vy)

                   (format t "~&CONTINUE-RIGHT frag=~A~%"
                           (type-of
                            (visual-fragment-segment frag)))

                   (when frag

                     (let ((segment    (visual-fragment-segment frag)))

                       (when (and segment (typep segment 'math-segment))

                         (let* ((math-offset
                                 (- (editor-cursor-x editor)
                                    (visual-fragment-logical-start frag)))

                                (new-offset
                                 (math-right
                                  segment
                                  math-offset
                                  *atlas*)))

                           (when (and new-offset (typep new-offset 'math-caret-site))

                             (format t "~&MATH-OFFSET = ~A NEW-OFFSET = ~A~%"
                                     math-offset (math-caret-site-offset new-offset))

                             (format t "~&VisualFragmentLogicalStart: ~A~%" (visual-fragment-logical-start frag))

                             (format t  "~&BEFORE new-offset: logical-col=~A y=~A~%"
                                     (+ (visual-fragment-logical-start frag)
                                        math-offset)
                                     (editor-cursor-y editor))

                             (let ((logical-col
                                    (+ (visual-fragment-logical-start frag)
                                       (math-caret-site-offset new-offset)
                                       )))

                               (format t "~&incremented logical-col already for the new position~%")
                               (format t "~&SETTING LOGICAL in MATH-BRANCH~%")
                               (format t  "~&BEFORE SET-LOGICAL-CURSOR-CANONICAL logical-col=~A y=~A~%"
                                       logical-col
                                       (editor-cursor-y editor))

                               (%set-logical-cursor-canonical
                                editor
                                logical-col
                                (editor-cursor-y editor))

                               (return-from move-right t)))

                           ;; else continue on the next candidate
                           (format t "~&candidates after math in move-right: ~A~%" (list candidates))
                           (setf frag (second candidates))

                           ))))

                   (cond
                     ;; inside fragment → move right within row
                     ((and frag
                           (< vx (visual-fragment-v-col-end frag)))
                      (setf new-vx (1+ vx) ;;(1+ vx)
                            new-vy cur-vy))
                     ;; at end of fragment/row → go to first column of next visual row
                     ((< cur-vy (1- total-rows))
                      (if (and row-frags (> (length row-frags) 0))
                          (setf new-vy next-vy
                                new-vx 0)
                          ;; no fragments → stay
                          (setf new-vy cur-vy
                                new-vx vx)))
                     ;; bottom-right of buffer → stay
                     (t
                      (setf new-vx vx;;(1+ vx)
                            new-vy cur-vy)))

                   (multiple-value-bind (lx ly)
                       (visual->logical editor new-vy new-vx)
                     ;;(visual->logical editor new-vy new-vx)
                     ;;(pixel-x->logical editor new-vy target-x)
                     ;;(%set-logical-cursor editor lx ly))))
                     (format t "~&SETTING LOGICAL~%")
                     (%set-logical-cursor-canonical editor lx ly))))

               (continue-logical-right ()
                 ;; else
                 ;; LOGICAL LEFT (wrap-mode OFF)
                 (let* ((buf (editor-buffer editor))
                        (lx  (editor-cursor-x editor))
                        (ly  (editor-cursor-y editor))
                        (len (%line-length buf ly)))
                   (cond
                     ((< lx len)
                      (%set-logical-cursor-canonical editor (1+ lx) ly))
                     ((< ly (1- (buffer-line-count buf)))
                      (let ((prev-len (%line-length buf (1+ ly))))
                        (%set-logical-cursor-canonical editor prev-len (1+ ly))))
                     (t
                      (%set-logical-cursor-canonical editor lx ly))))
                 ))

        (format t "~&MOVE CANDIDATES:~%")

        (loop for f in candidates
              do
              (format t
                      "  ~A [~A,~A]~%"
                      (type-of
                       (visual-fragment-segment f))
                      (visual-fragment-logical-start f)
                      (visual-fragment-logical-end f)))

        (format t "~&ENTER-MATH-BLOCK~%")

        (format t "~&MOVE-RIGHT col=~A~%"
                (editor-cursor-x editor))

        (let ((line-end
               (visible-line-end editor
                                 (editor-cursor-y editor))))

          (unless frag

            (format t "~&NO-FRAG x=~A end=~A~%"
                    (editor-cursor-x editor)
                    line-end)

            ;; caret sitting after final fragment
            (when (= (editor-cursor-x editor)
                     line-end)

              ;; move to next line if possible
              (when (< (editor-cursor-y editor)
                       (1- (buffer-line-count
                            (editor-buffer editor))))

                (%set-logical-cursor-canonical
                 editor
                 0
                 (1+ (editor-cursor-y editor)))

                (return-from move-right t)))

            (return-from move-right nil)))

        ;;(when frag

          #|
          (let ((segment    (visual-fragment-segment frag)))

            (when (and segment (typep segment 'math-segment))

              (let* ((math-offset
                      (- (editor-cursor-x editor)
                         (visual-fragment-logical-start frag)))

                     (new-offset
                      (math-right
                       segment
                       math-offset
                       *atlas*)))

                (when (and new-offset (typep new-offset 'math-caret-site))

                  (let ((logical-col
                         (+ (visual-fragment-logical-start frag)
                            (math-caret-site-offset new-offset))))

                    (%set-logical-cursor-canonical
                     editor
                     logical-col
                     (editor-cursor-y editor))

                    (return-from move-right t)))

                (continue-logical-right)

                )))
          |#
          (if (editor-wrap-mode editor)
              (continue-right)
              (continue-logical-right))

          (setf (editor-cursor-mutation editor) :move-right)
          (%exit-vertical-geometry-if-needed editor)

          (format t
                  "~&MOVE-RIGHT EXIT cursor=(~A,~A)~%"
                  (editor-cursor-x editor)
                  (editor-cursor-y editor))

          ))))

(defun math-up
    (segment offset atlas)

  (let* ((layout
          (math-segment-layout
           segment
           atlas))

         (site
          (layout-offset->site
           layout
           offset)))

    (when site
      (let ((next-site
             (caret-site-above
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-up (editor)

  (format t "~&>>> MOVE-UP CALLED <<<~%")

  ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
  (multiple-value-bind (vx vy)
      (logical->visual editor
                       (editor-cursor-y editor)
                       (editor-cursor-x editor))

    (let* ((layout      (editor-visual-lines editor))
           (frags       (visual-layout-fragments layout))
           (display-map (visual-layout-display-map layout))
           (total-rows  (visual-layout-total-rows layout))
           (cur-vy      (min vy (max 0 (1- total-rows))))
           (new-vy      (max 0 (1- cur-vy)))

           (candidates
            (fragments-at-position
             frags
             (editor-cursor-y editor)
             (source->display
              display-map
              (editor-cursor-x editor))))

           (frag
            (select-fragment-for-cursor
             candidates))

           )


      (format t "~&MOVE CANDIDATES:~%")

      (loop for f in candidates
            do
            (format t
                    "  ~A [~A,~A]~%"
                    (type-of
                     (visual-fragment-segment f))
                    (visual-fragment-logical-start f)
                    (visual-fragment-logical-end f)))

      (when frag

        (let ((segment (visual-fragment-segment frag)))

          (when (and segment (typep segment 'math-segment))

            (let* ((math-offset
                    (- (editor-cursor-x editor)
                       (visual-fragment-logical-start frag)))

                   (new-offset
                    (math-up
                     segment
                     math-offset
                     *atlas*)))

              (when (and new-offset (typep new-offset 'math-caret-site))

                (let ((logical-col
                       (+ (visual-fragment-logical-start frag)
                          (math-caret-site-offset new-offset))))

                  (%set-logical-cursor-canonical
                   editor
                   logical-col
                   (editor-cursor-y editor))

                  (return-from move-up t)))

              )))

        (if (editor-wrap-mode editor)

            (let* ((segment (visual-fragment-segment frag))
                   (target-x   (cursor-pixel-x
                                editor
                                (editor-cursor-y editor)
                                (editor-cursor-x editor)))
                   (target-y   (cursor-pixel-y
                                editor
                                (editor-cursor-y editor)
                                (editor-cursor-x editor)))
                   (math-target-y
                    (when (and segment (typep segment 'math-segment))
                      (next-math-caret-y
                       segment
                       *atlas*
                       target-y
                       :up))))

              #|
              (format t
              "~&MATH TARGET Y: ~S~%"
              math-target-y)

              (when math-target-y
              (setf target-y math-target-y))
              |#

              (setf new-vy (min new-vy (1- total-rows)))
              (multiple-value-bind (lx ly)
                  (visual->logical editor new-vy vx)
                ;;(pixel-y->logical editor new-vy target-y target-x)
                ;;(%set-logical-cursor editor lx ly))))
                (%set-logical-cursor-canonical editor lx ly)))

            ;;then
            ;; LOGICAL MOVEMENT (wrap-mode OFF)
            (let* ((buf (editor-buffer editor))
                   (lx  (editor-cursor-x editor))
                   (ly  (editor-cursor-y editor)))
              (if (> ly 0)
                  (let* ((prev-len (%line-length buf (1- ly)))
                         (new-x   (min lx prev-len)))
                    ;;(%set-logical-cursor editor new-x (1- ly)))
                    (%set-logical-cursor-canonical editor new-x (1- ly)))
                  ;;(%set-logical-cursor editor lx ly))))
                  (%set-logical-cursor-canonical editor lx ly)))
            )

        (setf (editor-cursor-mutation editor) :move-up)
        (%exit-vertical-geometry-if-needed editor)))))

(defun math-down
    (segment offset atlas)

  (let* ((layout
          (math-segment-layout
           segment
           atlas))

         (site
          (layout-offset->site
           layout
           offset)))

    (when site
      (let ((next-site
             (caret-site-below
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-down (editor)

  (format t "~&>>> MOVE-DOWN CALLED <<<~%")

  ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
  (multiple-value-bind (vx vy)
      (logical->visual editor
                       (editor-cursor-y editor)
                       (editor-cursor-x editor))

    (let* ((layout      (editor-visual-lines editor))
           (frags       (visual-layout-fragments layout))
           (display-map (visual-layout-display-map layout))
           (total-rows  (visual-layout-total-rows layout))
           (cur-vy      (min vy (max 0 (1- total-rows))))
           (new-vy      (min (1+ cur-vy) (1- total-rows)))

           (candidates
            (fragments-at-position
             frags
             (editor-cursor-y editor)
             (source->display
              display-map
              (editor-cursor-x editor))))

           (frag
            (select-fragment-for-cursor
             candidates))

           )

      (format t "~&MOVE CANDIDATES:~%")

      (loop for f in candidates
            do
            (format t
                    "  ~A [~A,~A]~%"
                    (type-of
                     (visual-fragment-segment f))
                    (visual-fragment-logical-start f)
                    (visual-fragment-logical-end f)))

      (when frag

        (let ((segment (visual-fragment-segment frag)))

          (when (and segment (typep segment 'math-segment))

            (let* ((math-offset
                    (- (editor-cursor-x editor)
                       (visual-fragment-logical-start frag)))

                   (new-offset
                    (math-down
                     segment
                     math-offset
                     *atlas*)))

              (when (and new-offset (typep new-offset 'math-caret-site))

                (let ((logical-col
                       (+ (visual-fragment-logical-start frag)
                          (math-caret-site-offset new-offset))))

                  (%set-logical-cursor-canonical
                   editor
                   logical-col
                   (editor-cursor-y editor))

                  (return-from move-down t)))

              )))

        (if (editor-wrap-mode editor)

            (let ((target-x (cursor-pixel-x
                             editor
                             (editor-cursor-y editor)
                             (editor-cursor-x editor)))
                  (target-y (cursor-pixel-y
                             editor
                             (editor-cursor-y editor)
                             (editor-cursor-x editor))))

              (multiple-value-bind (lx ly)
                  ;;(visual->logical editor new-vy vx)
                  (visual->logical editor new-vy vx)
                ;;(pixel-y->logical editor new-vy (1+ target-y) target-x)
                ;;(%set-logical-cursor editor lx ly))))
                (%set-logical-cursor-canonical editor lx ly)))

            ;; then
            ;; LOGICAL MOVEMENT (wrap-mode OFF)
            (let* ((buf    (editor-buffer editor))
                   (lx     (editor-cursor-x editor))
                   (ly     (editor-cursor-y editor))
                   (nlines (buffer-line-count buf)))
              (if (< ly (1- nlines))
                  (let* ((next-len (%line-length buf (1+ ly)))
                         (new-x   (min lx next-len)))
                    ;;(%set-logical-cursor editor new-x (1+ ly)))
                    (%set-logical-cursor-canonical editor new-x (1+ ly)))
                  ;;(%set-logical-cursor editor lx ly))))
                  (%set-logical-cursor-canonical editor lx ly)))
            )

        (setf (editor-cursor-mutation editor) :move-down)
        (%exit-vertical-geometry-if-needed editor)))))

(defun page-down (editor)
  (let* ((vp   (editor-viewport editor))
         (rows (floor (/ (editor-viewport-height vp)
                         ;;(visual-layout-default-line-height (editor-visual-lines editor))
                         (round (glyph-atlas-line-height *atlas*))
                         )))
         (new-y (+ (editor-cursor-y editor) rows)))
    #|
    (setf (editor-cursor-y editor)
    (min new-y (1- (buffer-line-count (editor-buffer editor)))))
    (setf (editor-cursor-mutation editor) :move)
    (sync-cursor-state editor)))
    |#
    (%set-logical-cursor-canonical editor
                                   (editor-cursor-x editor)
                                   (min new-y (1- (buffer-line-count (editor-buffer editor)))))
    (setf (editor-cursor-mutation editor) :move)))


(defun page-up (editor)
  (let* ((vp   (editor-viewport editor))
         (rows (floor (/ (editor-viewport-height vp)
                         ;;(visual-layout-default-line-height (editor-visual-lines editor))
                         (round (glyph-atlas-line-height *atlas*))
                         )))
         (new-y (- (editor-cursor-y editor) rows)))
    #|
    (setf (editor-cursor-y editor)
    (max new-y 0))
    (setf (editor-cursor-mutation editor) :move)
    (sync-cursor-state editor)))
    |#
    (%set-logical-cursor-canonical editor
                                   (editor-cursor-x editor)
                                   (max new-y 0))
    (setf (editor-cursor-mutation editor) :move)))

;;; ------------------------------------------------------------
;;; Word-wise movement (logical)
;;; ------------------------------------------------------------

(defun %whitespace-char-p (ch)
  (or (char= ch #\Space)
      (char= ch #\Tab)))

(defun %forward-pos (editor x y)
  (if (editor-wrap-mode editor)
      ;; VISUAL forward movement (wrap across rows)
      (multiple-value-bind (vx vy)
          (logical->visual editor y x)
        (let* ((layout     (editor-visual-lines editor))
               (rows       (visual-layout-rows layout))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (frag       (find-fragment-in-row layout cur-vy vx)))
          (cond
            ;; inside fragment → move right
            ((and frag
                  (< vx (1- (visual-fragment-v-col-end frag))))
             (let ((new-vx (1+ vx)))
               (multiple-value-bind (lx ly)
                   (visual->logical editor cur-vy new-vx)
                 (values lx ly t)))
             )
            ;; at end of row → go to first column of next row
            ((< cur-vy (1- total-rows))
             (let* ((next-vy   (1+ cur-vy))
                    (row-frags (gethash next-vy rows)))
               (if (and row-frags (> (length row-frags) 0))
                   (multiple-value-bind (lx ly)
                       (visual->logical editor next-vy 0)
                     (values lx ly t))
                   (values x y nil))))
            ;; bottom-right → no movement
            (t
             (values x y nil))))
        ;; LOGICAL forward movement
        (let* ((buf  (editor-buffer editor))
               (nlines (buffer-line-count buf)))
          (if (>= y nlines)
              (values x y nil)
              (let* ((line (buffer-line buf y))
                     (visible-end (visible-line-end editor
                                                    (editor-cursor-y editor)))
                     (len  (or visible-end (length line))))
                (cond
                  ((< x len)
                   (values (1+ x) y t))
                  ((< y (1- nlines))
                   (values 0 (1+ y) t))
                  (t
                   (values x y nil)))))))))

(defun %backward-pos (editor x y)
  (if (editor-wrap-mode editor)
      ;; VISUAL backward movement (wrap across rows)
      (multiple-value-bind (vx vy)
          (logical->visual editor y x)
        (let* ((layout     (editor-visual-lines editor))
               (rows       (visual-layout-rows layout))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (frag       (find-fragment-in-row layout cur-vy vx)))
          (cond
            ;; inside fragment and not at its start → move left
            ((and frag
                  (> vx (visual-fragment-v-col-start frag)))
             (let ((new-vx (1- vx)))
               (multiple-value-bind (lx ly)
                   (visual->logical editor cur-vy new-vx)
                 (values lx ly t))))
            ;; at start of row → go to last column of previous row
            ((> cur-vy 0)
             (let* ((prev-vy   (1- cur-vy))
                    (row-frags (gethash prev-vy rows)))
               (if (and row-frags (> (length row-frags) 0))
                   (let* ((last-frag-index (aref row-frags (1- (length row-frags))))
                          (last-frag       (aref (visual-layout-fragments layout)
                                                 last-frag-index))
                          (visible-end     (visible-line-end editor
                                                             (editor-cursor-y editor)))
                          (last-col        (1- (visual-fragment-v-col-end last-frag)))
                          ;;(last-col        (visual-fragment-v-col-end last-frag))
                          )
                     (multiple-value-bind (lx ly)
                         (visual->logical editor prev-vy (or visible-end last-col))
                       (values lx ly t)))
                   (values x y nil))))
            ;; top-left → no movement
            (t
             (values x y nil))))
        ;; LOGICAL backward movement (unchanged)
        (cond
          ((> x 0)
           (values (1- x) y t))
          ((> y 0)
           (let* ((py   (1- y))
                  (visible-end     (visible-line-end editor
                                                     (editor-cursor-y editor)))
                  (plen (or visible-end (length (buffer-line (editor-buffer editor) py)) )))
             (values plen py t)))
          (t
           (values x y nil))))))

(defun %char-at (buffer x y)
  (let* ((nlines (buffer-line-count buffer)))
    (if (or (< y 0) (>= y nlines))
        nil
        (let* ((line (buffer-line buffer y))
               (visible-end
                (visible-line-end
                 *current-editor*
                 (editor-cursor-y *current-editor*)))
               (len  (or visible-end (length line) )))

          (if (or (<= x 0) (>= x len))
              nil
              (char line x))))))

(defun move-word-right (editor)
  (let* ((buf (editor-buffer editor))
         (x   (editor-cursor-x editor))
         (y   (editor-cursor-y editor)))
    ;; ensure progress
    (multiple-value-bind (nx ny moved-p)
        (%forward-pos editor x y)
      (unless moved-p
        (return-from move-word-right
          ;;(sync-cursor-state editor :mode :logical)))
          (%set-logical-cursor-canonical editor x y)))
      (setf x nx y ny))
    ;; scan until word start
    (loop
     (let* ((ch  (%char-at buf x y))
            (pch (multiple-value-bind (px py moved-p)
                     (%backward-pos editor x y)
                   (declare (ignore moved-p))
                   (%char-at buf px py))))
       (cond
         ((null ch) (return))
         ((and (not (%whitespace-char-p ch))
               (or (null pch)
                   (%whitespace-char-p pch)))
          (return))
         (t
          (multiple-value-bind (nx ny moved-p)
              (%forward-pos editor x y)
            (unless moved-p (return))
            (setf x nx y ny))))))

    ;;(%set-logical-cursor editor x y)
    (%set-logical-cursor-canonical editor x y)
    (setf (editor-cursor-mutation editor) :move-word-right)
    (%exit-vertical-geometry-if-needed editor)))

(defun move-word-left (editor)
  (let* ((buf (editor-buffer editor))
         (x   (editor-cursor-x editor))
         (y   (editor-cursor-y editor)))
    ;; ensure progress
    (multiple-value-bind (nx ny moved-p)
        (%backward-pos editor x y)
      (unless moved-p
        (return-from move-word-left
          ;;(sync-cursor-state editor :mode :logical)))
          (%set-logical-cursor-canonical editor x y)))
      (setf x nx y ny))
    ;; scan backward until word start
    (loop
     (let* ((ch  (%char-at buf x y))
            (pch (multiple-value-bind (px py moved-p)
                     (%backward-pos editor x y)
                   (declare (ignore moved-p))
                   (%char-at buf px py))))
       (cond
         ((null ch) (return))
         ((and (not (%whitespace-char-p ch))
               (or (null pch)
                   (%whitespace-char-p pch)))
          (return))
         (t
          (multiple-value-bind (nx ny moved-p)
              (%backward-pos editor x y)
            (unless moved-p (return))
            (setf x nx y ny))))))

    ;;(%set-logical-cursor editor x y)
    (%set-logical-cursor-canonical editor x y)
    (setf (editor-cursor-mutation editor) :move-word-left)
    (%exit-vertical-geometry-if-needed editor)))
