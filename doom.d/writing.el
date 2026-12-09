;;; writing.el --- Review agent-written prose in Org files -*- lexical-binding: t; -*-

;; An Org file opts in with a `#+WRITING:' line in its header.  In such a file,
;; text without a marker is the author's, and agents follow the `writing-files'
;; skill, which lets them write only these:
;;
;;   #+AI:          above an element an agent wrote: a paragraph, list, table,
;;                  block or heading line.  Deleting the line approves it.
;;   #+AI: replace  below an approved element, above a proposed rewording of it.
;;   # Agent: …     a one-line note.  Approving it turns it into `# ok: …',
;;                  which the next agent round carries out.

(require 'org)
(require 'org-element)
(require 'smerge-mode)
(require 'cl-lib)

(defgroup writing nil "Review agent-written prose in Org files." :group 'org)

(defface writing-pending
  '((((background dark)) :background "#232c3a" :extend t)
    (t :background "#efe6f6" :extend t))
  "Agent text and notes awaiting the author's review.")

(defface writing-changed '((t :inherit diff-refine-added))
  "Words a replacement changes, compared with the element it would replace.")

(defface writing-fringe '((t :inherit font-lock-keyword-face))
  "Bar beside agent text awaiting review.")

(defconst writing--item-regexp
  "^[ \t]*\\(?:\\(#\\+ai:\\)[ \t]*\\(replace\\)?[ \t]*$\\|# Agent:\\)"
  "A marker line, or the start of a note.  Matched case-insensitively.")

(defconst writing--fringe
  (propertize " " 'display '(right-fringe vertical-bar writing-fringe))
  "Fringe bar for a pending line; diff-hl owns the left fringe.")

(defconst writing--markable
  '(headline paragraph plain-list table src-block example-block quote-block
    verse-block center-block special-block export-block fixed-width
    footnote-definition dynamic-block)
  "Elements that opting in marks; anything nested in one goes with it.")

(defvar-local writing--pending 0 "Number of items awaiting review, for the mode line.")
(defvar-local writing--timer nil "Timer that refreshes the highlights after edits.")
(defvar writing-mode)

(defun writing--keyword ()
  "Return the start of the `#+WRITING:' line in the file header, or nil."
  (org-with-wide-buffer
   (goto-char (point-min))
   (let ((case-fold-search t)
         (header-end (save-excursion
                       (if (re-search-forward org-outline-regexp-bol nil t)
                           (match-beginning 0)
                         (point-max)))))
     (when (re-search-forward "^#\\+writing:" header-end t)
       (match-beginning 0)))))

(defun writing--text-end (element)
  "Return where the text of ELEMENT ends; a heading counts as its line alone."
  (save-excursion
    (if (eq (org-element-type element) 'headline)
        (progn (goto-char (org-element-begin element)) (line-end-position))
      (goto-char (org-element-end element))
      (skip-chars-backward " \t\n")
      (point))))

(defun writing--after (element)
  "Return where ELEMENT ends, with its trailing blank lines.
A heading counts as its line alone."
  (if (eq (org-element-type element) 'headline)
      (save-excursion (goto-char (org-element-begin element)) (line-beginning-position 2))
    (org-element-end element)))

(defun writing--original (marker)
  "Return the bounds of the element that a replacement at MARKER would replace.
That is the outermost element ending right above the marker, so a whole list
rather than its last item.  Headings, keywords and comments are never replaced."
  (save-excursion
    (goto-char marker)
    (skip-chars-backward " \t\n")
    (unless (bobp)
      (let ((element (org-element-at-point)))
        (while (let ((parent (org-element-parent element)))
                 (and parent
                      (not (memq (org-element-type parent) '(section headline org-data)))
                      (<= (org-element-end parent) marker)))
          (setq element (org-element-parent element)))
        (unless (memq (org-element-type element) '(headline keyword comment))
          (cons (org-element-begin element) (writing--text-end element)))))))

(defun writing--items ()
  "Return the items awaiting review, in buffer order.
Each is a plist: :kind is `ai', `replace' or `note'; :begin is the start of
its marker or note line; :text and :end bound the text it marks; :after is
where it ends with its trailing blank lines; and :original bounds the element
a replacement would replace."
  (let ((case-fold-search t) items)
    (org-with-wide-buffer
     (goto-char (point-min))
     (while (re-search-forward writing--item-regexp nil t)
       (let ((begin (match-beginning 0))
             (marker (match-beginning 1))
             (replace (match-beginning 2))
             (line-end (line-end-position)))
         ;; Skips look-alikes inside source and example blocks.
         (when (eq (org-element-type (save-match-data (org-element-at-point begin)))
                   (if marker 'keyword 'comment))
           (forward-line 1)
           (cond
            ((not marker)
             (push (list :kind 'note :begin begin :text begin :end line-end :after (point))
                   items))
            ((not (looking-at-p "[ \t]*$"))
             (let ((element (org-element-at-point)))
               (push (list :kind (if replace 'replace 'ai) :begin begin :text (point)
                           :end (writing--text-end element) :after (writing--after element)
                           :original (and replace (writing--original begin)))
                     items))))))))
    (nreverse items)))

(defun writing--highlight (begin end)
  "Tint BEGIN to END as pending, with a bar beside each of its lines."
  (let ((overlay (make-overlay begin (min (point-max) (1+ end)))))
    (overlay-put overlay 'writing t)
    (overlay-put overlay 'face 'writing-pending))
  (save-excursion
    (goto-char begin)
    (while (progn
             (let ((overlay (make-overlay (point) (point))))
               (overlay-put overlay 'writing t)
               (overlay-put overlay 'before-string writing--fringe))
             (and (zerop (forward-line 1)) (< (point) end))))))

(defun writing--refresh ()
  "Redraw the review highlights and the pending count."
  (org-with-wide-buffer
   (remove-overlays (point-min) (point-max) 'writing t)
   (let ((items (writing--items)))
     (setq writing--pending (length items))
     (dolist (item items)
       (writing--highlight (plist-get item :begin) (plist-get item :end))
       (when-let* ((original (plist-get item :original)))
         (with-demoted-errors "Writing: no word diff: %S"
           (smerge-refine-regions (car original) (cdr original)
                                  (plist-get item :text) (plist-get item :end)
                                  nil nil '((writing . t))
                                  '((writing . t) (face . writing-changed) (priority . 1))))))))
  (force-mode-line-update))

(defun writing--schedule (&rest _)
  "Refresh the highlights shortly after the latest change."
  (when (timerp writing--timer) (cancel-timer writing--timer))
  (setq writing--timer (run-with-timer 0.3 nil #'writing--refresh-buffer (current-buffer))))

(defun writing--refresh-buffer (buffer)
  "Refresh BUFFER if it is still a writing buffer."
  (when (buffer-live-p buffer)
    (with-current-buffer buffer
      (setq writing--timer nil)
      (when writing-mode (writing--refresh)))))

(defun writing--item-at-point ()
  "Return the item whose marker or text contains point."
  (or (cl-find-if (lambda (item) (<= (plist-get item :begin) (point) (plist-get item :end)))
                  (writing--items))
      (user-error "No agent text or note here")))

(defun writing--accept (item)
  "Approve ITEM."
  (pcase (plist-get item :kind)
    ('note (save-excursion
             (goto-char (plist-get item :begin))
             (let ((case-fold-search t)) (re-search-forward "# Agent:"))
             (replace-match "# ok:" t t)))
    ('ai (delete-region (plist-get item :begin) (plist-get item :text)))
    ('replace
     (let ((original (or (plist-get item :original)
                         (user-error "No element above this proposal to replace"))))
       (delete-region (car original) (plist-get item :text))))))

(defun writing-accept ()
  "Approve the agent text, replacement or note at point.
A replacement takes the place of the element above it, and a note becomes a
`# ok:' instruction for the next agent round."
  (interactive)
  (writing--accept (writing--item-at-point)))

(defun writing--scope ()
  "Return the region, or else the subtree at point, as a list of two positions.
Before the first heading, the subtree is the text above that heading."
  (if (use-region-p)
      (list (region-beginning) (region-end))
    (save-excursion
      (if (org-before-first-heading-p)
          (list (point-min) (progn (outline-next-heading) (point)))
        (org-back-to-heading t)
        (list (point) (progn (org-end-of-subtree t t) (point)))))))

(defun writing-accept-all (begin end)
  "Approve everything awaiting review between BEGIN and END.
Interactively, that is the region, or else the subtree at point."
  (interactive (writing--scope))
  (let ((items (nreverse (cl-remove-if-not
                          (lambda (item) (and (<= begin (plist-get item :text)) (< (plist-get item :text) end)))
                          (writing--items)))))
    (unless items (user-error "Nothing awaits review here"))
    ;; From the last item back, so the positions of earlier items stay valid.
    (atomic-change-group
      (dolist (item items) (writing--accept item)))
    (message "Approved %d" (length items))))

(defun writing-reject ()
  "Delete the agent text, replacement or note at point.
Rejecting a heading deletes its line only, never the subtree below it."
  (interactive)
  (let ((item (writing--item-at-point)))
    (delete-region (plist-get item :begin) (plist-get item :after))))

(defun writing--visit (item)
  "Move to ITEM and reveal it."
  (unless item (user-error "Nothing else awaits review in that direction"))
  (goto-char (plist-get item :text))
  (org-fold-show-context))

(defun writing-next ()
  "Move to the next agent text or note awaiting review."
  (interactive)
  (writing--visit (cl-find-if (lambda (item) (> (plist-get item :text) (point)))
                              (writing--items))))

(defun writing-previous ()
  "Move to the previous agent text or note awaiting review."
  (interactive)
  (writing--visit (cl-find-if (lambda (item) (< (plist-get item :text) (point)))
                              (writing--items) :from-end t)))

(defun writing--header-end ()
  "Return where the file's leading property drawer and keyword lines end."
  (save-excursion
    (goto-char (point-min))
    (when (looking-at-p "[ \t]*:PROPERTIES:")
      (re-search-forward "^[ \t]*:END:" nil t)
      (forward-line 1))
    (let ((case-fold-search t))
      (while (and (looking-at-p "#\\+\\S-+:") (not (looking-at-p "#\\+ai:")))
        (forward-line 1)))
    (point)))

(defun writing--mark-all ()
  "Put a `#+AI:' line above every unmarked element outside commented subtrees."
  (let ((marked (mapcar (lambda (item) (plist-get item :text)) (writing--items)))
        starts)
    (org-element-map (org-element-parse-buffer 'element) writing--markable
      (lambda (element)
        (unless (or (memql (org-element-begin element) marked)
                    (cl-loop for node = element then (org-element-parent node)
                             while node
                             thereis (org-element-property :commentedp node)))
          (push (org-element-begin element) starts)))
      nil nil (append (remq 'headline writing--markable) '(drawer property-drawer)))
    (save-excursion
      (dolist (begin starts)
        (goto-char begin)
        (insert "#+AI:\n")))))

(defun writing-toggle ()
  "Make this Org file a writing file, or stop it being one.
Opting in marks every element already in the file as agent text awaiting
review, since nothing records who wrote it.  Opting out removes the
`#+WRITING:' line and leaves the markers."
  (interactive)
  (unless (derived-mode-p 'org-mode) (user-error "Writing review needs an Org buffer"))
  (if-let* ((keyword (writing--keyword)))
      (progn
        (delete-region keyword (save-excursion (goto-char keyword) (line-beginning-position 2)))
        (writing-mode -1)
        (message "No longer a writing file"))
    (atomic-change-group
      (save-excursion
        (goto-char (writing--header-end))
        (insert "#+WRITING:\n"))
      (writing--mark-all))
    (writing-mode 1)))

(defun writing--auto-save-p ()
  "Whether `auto-save-visited-mode' may save the current buffer now.
It saves writing buffers only, and only while the file is unchanged on disk,
so an agent's edit is never overwritten.  A buffer previewing a Write On
alternative is skipped, because Write On refuses that save."
  (and writing-mode
       (verify-visited-file-modtime)
       (not (memq 'write-on--guard-save before-save-hook))))

(define-minor-mode writing-mode
  "Highlight agent text awaiting review in an Org writing file.
The file saves itself when idle and reloads when an agent changes it, so
agents rarely edit a stale copy."
  :lighter nil
  (if writing-mode
      (progn
        (unless (derived-mode-p 'org-mode)
          (setq writing-mode nil)
          (user-error "Writing review needs Org mode"))
        (add-hook 'after-change-functions #'writing--schedule nil t)
        (add-hook 'after-revert-hook #'writing--schedule nil t)
        ;; Doom turns file notifications off globally and reverts on focus;
        ;; this buffer should reload while it is being looked at.
        (setq-local auto-revert-use-notify t)
        (auto-revert-mode 1)
        (writing--refresh))
    (remove-hook 'after-change-functions #'writing--schedule t)
    (remove-hook 'after-revert-hook #'writing--schedule t)
    (when (timerp writing--timer) (cancel-timer writing--timer))
    (auto-revert-mode -1)
    (org-with-wide-buffer (remove-overlays (point-min) (point-max) 'writing t))))

(defun writing-maybe-enable ()
  "Turn on `writing-mode' when this Org buffer's header has `#+WRITING:'."
  (when (writing--keyword) (writing-mode 1)))

(setq auto-save-visited-interval 2
      auto-save-visited-predicate #'writing--auto-save-p)
(auto-save-visited-mode 1)

(add-to-list 'mode-line-misc-info
             '(writing-mode (:eval (if (> writing--pending 0)
                                       (format " Review %d " writing--pending)
                                     " Reviewed "))))

(provide 'writing)
;;; writing.el ends here
