(defpackage :gl-editor.canonical.canonical
  (:use :cl)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-buffer
                :editor-selection-mode
                :editor-wrap-mode
                :editor-selection-active-p
                :editor-selection-start-x
                :editor-selection-start-y
                :editor-selection-end-x
                :editor-selection-end-y
                :editor-selection-start-vx
                :editor-selection-start-vy
                :editor-selection-end-vx
                :editor-selection-end-vy
                :editor-cursor-x
                :editor-cursor-y
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-visual-lines
                :editor-rect-end-x-per-row
		:editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :logical->visual
                :visual->logical
                :visual-layout-fragments
                :visual-layout-rows
                :visual-fragment-v-row)
  (:export
   :canonical-selection
   :make-canonical-selection
   :canonical-selection-logical-start
   :canonical-selection-logical-end
   :canonical-selection-active-p
   :canonical-selection-mode
   :visual->logical-exclusive
   :logical-exclusive->visual))

(in-package :gl-editor.canonical.canonical)

;;; ------------------------------------------------------------
;;; Canonical selection model (EXCLUSIVE logical world)
;;; ------------------------------------------------------------
;; This file defines two layers:
;;
;; 1. canonical-selection
;;    - Struct that stores selection in a *canonical* logical-exclusive
;;      coordinate system:
;;        logical-start = (line . col)
;;        logical-end   = (line . col)
;;      where COL is exclusive (cursor sits *after* the glyph).
;;    - This is the authoritative selection state for semantics
;;      (delete, paste, movement, etc.).
;;
;; 2. editor selection fields
;;    - Legacy / UI-facing fields on EDITOR:
;;        editor-selection-start-x / -y
;;        editor-selection-end-x   / -y
;;        editor-selection-start-vx / -vy
;;        editor-selection-end-vx   / -vy
;;    - These are still used by rendering and some geometry helpers.
;;    - They are kept in sync with canonical-selection via:
;;        sync-editor->canonical
;;        sync-canonical->editor
;;
;; IMPORTANT:
;;  - visual->logical / logical->visual are *inclusive* mappings
;;    provided by visual-lines.lisp.
;;  - canonical-selection uses *exclusive* logical columns.
;;  - The helpers visual->logical-exclusive and logical-exclusive->visual
;;    bridge between these worlds.
;;
;; Things you generally SHOULD NOT touch:
;;  - The struct definition of canonical-selection.
;;  - visual->logical-exclusive / logical-exclusive->visual.
;;  - sync-editor->canonical / sync-canonical->editor.
;;  - The exported API list unless you add new, clearly separated
;;    canonical helpers.
;;
;; Things you CAN evolve:
;;  - Higher-level semantics (delete, paste, movement) that consume
;;    canonical-selection.
;;  - Additional helpers that operate purely in the canonical world.


;;; ======================================================================
;;; SELECTION SUBSYSTEM — ARCHITECTURE OVERVIEW
;;; ======================================================================
;; This file contains TWO PARALLEL SELECTION MODELS:
;;
;;   1. VISUAL-INCLUSIVE WORLD  (legacy)
;;   2. LOGICAL-EXCLUSIVE WORLD (new canonical model)
;;
;; The editor historically operated entirely in the VISUAL-INCLUSIVE world:
;;
;;   - selection-start-x/y and selection-end-x/y are INCLUSIVE
;;   - selection-start-vx/vy and selection-end-vx/vy are INCLUSIVE
;;   - rectangular, ladder, visual-rectangular, vertical modes all assume
;;     inclusive endpoints
;;   - selection-bounds-logical returns inclusive spans
;;   - extract-selection-text-* functions use inclusive spans
;;   - delete-selection-logical uses inclusive spans
;;
;; This visual-inclusive model MUST NOT be removed or rewritten.
;; It drives:
;;   - rendering
;;   - hit-testing
;;   - rectangular geometry
;;   - wrap-mode geometry
;;   - visual cursor placement
;;   - movement feedback
;;
;; ----------------------------------------------------------------------
;; NEW: CANONICAL LOGICAL-EXCLUSIVE MODEL
;; ----------------------------------------------------------------------
;; Modern editors (VSCode, Sublime, IntelliJ, Emacs rectangle mode) operate
;; internally on EXCLUSIVE spans:
;;
;;     [start, end)   ; end is NOT included
;;
;; This avoids off-by-one errors in:
;;   - copy
;;   - cut
;;   - delete
;;   - paste
;;   - movement
;;   - rectangular operations
;;   - wrap-mode operations
;;
;; To support this, we introduce:
;;
;;   (defstruct canonical-selection
;;     logical-start   ;; (line . col), exclusive
;;     logical-end     ;; (line . col), exclusive
;;     active-p
;;     mode)
;;
;; This struct is stored inside EDITOR-STATE as EDITOR-CANONICAL-SELECTION.
;;
;; IMPORTANT:
;;   - canonical-selection NEVER replaces the legacy visual-inclusive fields.
;;   - canonical-selection NEVER drives rendering directly.
;;   - canonical-selection ONLY drives buffer operations (copy/cut/delete/paste).
;;
;; ----------------------------------------------------------------------
;; SEMANTIC MAPPINGS (inclusive ↔ exclusive)
;; ----------------------------------------------------------------------
;; These functions convert between the two worlds:
;;
;;   visual->logical-exclusive
;;   logical-exclusive->visual
;;
;; They use the existing geometry mappings:
;;
;;   visual->logical
;;   logical->visual
;;
;; but add the semantic conversion:
;;
;;   inclusive → exclusive
;;   exclusive → inclusive
;;
;; ----------------------------------------------------------------------
;; WHAT MUST NOT BE TOUCHED
;; ----------------------------------------------------------------------
;; DO NOT modify:
;;   - selection-start-x/y, selection-end-x/y
;;   - selection-start-vx/vy, selection-end-vx/vy
;;   - selection-bounds-visual
;;   - selection-bounds-vertical
;;   - extract-selection-text-rectangular
;;   - extract-selection-text-visual
;;   - visual geometry functions
;;   - wrap-mode geometry
;;   - rectangular geometry
;;
;; These are the VISUAL-INCLUSIVE world and must remain intact.
;;
;; ----------------------------------------------------------------------
;; WHAT WILL BE MIGRATED LATER
;; ----------------------------------------------------------------------
;; After canonical-selection is fully wired, we will migrate:
;;
;;   - selection-bounds-logical → canonical-exclusive
;;   - extract-selection-text-logical → canonical-exclusive
;;   - delete-selection-logical → canonical-exclusive
;;   - paste → canonical-exclusive
;;   - movement → canonical-exclusive
;;   - display bridging → logical-exclusive → visual-inclusive
;;
;; This migration is done INCREMENTALLY, subsystem by subsystem.
;;
;; ----------------------------------------------------------------------
;; SUMMARY
;; ----------------------------------------------------------------------
;; This file now contains:
;;
;;   - Legacy visual-inclusive selection (unchanged)
;;   - Canonical logical-exclusive selection (new)
;;   - Semantic mappings between the two worlds (new)
;;
;; The editor will continue to operate visually exactly as before, but
;; buffer operations will become consistent, predictable, and professional.
;;
;;; ======================================================================

;; The exclusive world
(defstruct canonical-selection
  logical-start   ;; (line . col), always exclusive
  logical-end     ;; (line . col), always exclusive
  active-p
  mode)

;; Semantic bridges
(defun visual->logical-exclusive (editor vy vx)
  "Convert visual-inclusive coords → logical-exclusive coords."
  (multiple-value-bind (lx ly)
      (visual->logical editor vy vx)
    ;; inclusive → exclusive
    (values ly (1+ lx))))

(defun logical-exclusive->visual (editor line col)
  "Convert logical-exclusive coords → visual-inclusive coords."
  ;; exclusive col means cursor sits *after* the glyph
  (multiple-value-bind (vx vy)
      (logical->visual editor line (max 0 (1- col)))
    (values vy vx)))
