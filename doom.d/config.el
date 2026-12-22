;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!

;; Tree-sitter grammars from Nix
(when-let ((grammar-path (getenv "TREESIT_GRAMMAR_PATH")))
  (add-to-list 'treesit-extra-load-path grammar-path))
;; Fallback: find grammars in nix store
(dolist (dir (file-expand-wildcards "/nix/store/*-emacs-treesit-grammars/lib"))
  (add-to-list 'treesit-extra-load-path dir))

;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets.

;; Doom exposes five (optional) variables for controlling fonts in Doom. Here
;; are the three important ones:
;;
;; + `doom-font'
;; + `doom-variable-pitch-font'
;; + `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;;
;; They all accept either a font-spec, font string ("Input Mono-12"), or xlfd
;; font string. You generally only need these two:
;; (setq doom-font (font-spec :family "monospace" :size 12 :weight 'semi-light)
;;       doom-variable-pitch-font (font-spec :family "sans" :size 13))

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;; (setq doom-theme 'doom-moonlight)

(push (expand-file-name "themes" doom-user-dir) custom-theme-load-path)
(push (expand-file-name "themes" doom-user-dir) load-path)
(setq doom-theme 'doom-solarized-light)

;; Purple accents in place of doom-solarized-light's blues and teals. A spec
;; set here replaces the theme's whole spec for that face, so each one repeats
;; the attributes the theme gave it.
(custom-theme-set-faces! 'doom-solarized-light
  '(outline-1 :foreground "#8e5bc8" :weight bold :extend t)
  '(outline-4 :foreground "#9f86d6" :weight bold :extend t)
  '(org-meta-line :foreground "#6c71c4")
  '(org-block :background "#f7f0f3" :extend t)
  '((org-block-begin-line org-block-end-line) :background "#f1e7f2" :extend t)
  '(region :background "#e4d9ef" :distant-foreground "#44555b" :extend t)
  '((cursor doom-modeline-bar) :background "#8e5bc8")
  '((org-list-dt writing-fringe) :foreground "#8e5bc8")
  '(hl-line :background "#eadff0")
  '(line-number-current-line :inherit (hl-line default) :foreground "#556b72"
    :weight bold :background "#ddcfe8"))

;; The default Symbols Nerd Font Mono is not installed; use our Nix font.
(setq nerd-icons-font-family "DroidSansM Nerd Font Mono")
(defun my/nerd-icons-font (&optional frame)
  "Use the installed Nerd Font for icon glyphs in FRAME."
  (with-selected-frame (or frame (selected-frame))
    (when (and (display-graphic-p)
               (find-font (font-spec :family nerd-icons-font-family)))
      (nerd-icons-set-font nerd-icons-font-family))))
(after! nerd-icons
  (add-hook 'after-make-frame-functions #'my/nerd-icons-font)
  (dolist (frame (frame-list)) (my/nerd-icons-font frame)))
 
(setq doom-font (font-spec :family "Iosevka"
                          :size (string-to-number (or (getenv "DOOM_FONT_SIZE") "16"))))
(setq doom-big-font (font-spec :family "Iosevka"
                              :size (string-to-number (or (getenv "DOOM_BIG_FONT_SIZE") "24"))))
;; Lora is the prose font in org (via `mixed-pitch-mode'). It must be set here,
;; not with `set-face-attribute': Doom reapplies these fonts on every theme
;; switch and font resize, which wiped a `set-face-attribute' Lora.
(setq doom-variable-pitch-font (font-spec :family "Lora" :size (font-get doom-font :size)))
;; Lora reads small next to Iosevka, so enlarge the font itself.
;; `mixed-pitch-set-height' would do it too, but it pins tables and code to an
;; absolute height that zen's text scaling then skips.
(add-to-list 'face-font-rescale-alist '("-Lora-" . 1.1))

;; ivy-posframe misbehaves in three ways, all from posframe caching its child
;; frame and copying state from the buffer it was opened over:
;; - it copies that buffer's `text-scale-mode' amount, so in zen (text-scale 2)
;;   the popup is huge;
;; - it takes the parent frame's font once at creation and keeps reusing that
;;   frame, so opening it under `doom-big-font-mode' leaves it big for good;
;; - if ivy exits without running its cleanup, the frame stays on screen as an
;;   empty dark box.
(after! ivy-posframe
  (setq posframe-text-scale-factor-function (lambda (_) 0)
        ;; the frame `font' parameter wants a name, not a font-spec
        ivy-posframe-font (font-xlfd-name doom-font))
  (defun my/ivy-posframe-reset ()
    "Throw away cached posframes so the next one is built fresh."
    (interactive)
    (posframe-delete-all))
  (add-hook 'doom-big-font-mode-hook #'my/ivy-posframe-reset)
  (add-hook 'writeroom-mode-hook #'my/ivy-posframe-reset)
  (add-hook 'minibuffer-exit-hook
            (defun my/ivy-posframe-hide-h ()
              (posframe-hide ivy-posframe-buffer))))


;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-enable-github-support t
      org-enable-reveal-js-support t
      org-enable-org-journal-support t
      org-enable-trello-support t
      org-projectile-file "~/org/TODOs.org"
      org-agenda-files '("~/org" "~/org/todos" "~/org/roam/personal" "~/org/roam/informal" "~/org/roam/daily")
      org-directory "~/org/")


(setq org-todo-keywords
      '((sequence "TODO(t)" "NEXT(n)" "|" "DONE(d)")))

;; Tags for inbox workflow
(setq org-tag-alist '((:startgroup . nil)
                      ("today" . ?t)
                      ("next" . ?n)
                      ("soon" . ?s)
                      ("someday" . ?d)
                      (:endgroup . nil)))

;; Function to read agenda overview header file
(defun my/agenda-overview-header ()
  "Read the agenda overview file and return its contents for display."
  (let ((file "~/MEGA/org/roam/personal/20260120102010-agenda_overview.org"))
    (if (file-exists-p file)
        (with-temp-buffer
          (insert-file-contents file)
          ;; Remove org-mode metadata lines (#+TITLE, etc.)
          (goto-char (point-min))
          (while (re-search-forward "^#\\+[A-Z_]+:.*\n" nil t)
            (replace-match ""))
          ;; Remove PROPERTIES drawers
          (goto-char (point-min))
          (while (re-search-forward ":PROPERTIES:\n\\(?:.*\n\\)*?:END:\n" nil t)
            (replace-match ""))
          (concat "\n" (string-trim (buffer-string)) "\n\n"))
      "")))

(defun my/agenda-overview-title ()
  "Return a centered 'Agenda Overview' title for the agenda buffer."
  (let ((title "Agenda Overview")
        (width (frame-width)))
    (concat "\n"
            (make-string (max 0 (floor (- (/ width 2) (/ (length title) 2)))) ? )
            title
            "\n\n")))

(defun my/org-agenda-overview-zen ()
  "Open agenda overview with zen mode (centered, large text). Zen turns off when you quit the agenda."
  (interactive)
  (org-agenda nil "o"))

(defun my/org-agenda-scheduled ()
  "Open the \"Scheduled (next month)\" agenda.

`org-agenda-get-scheduled' runs its `SCHEDULED:' search with NOERROR nil on
purpose, so when org's element cache disagrees with a buffer's text -- which
happens after agenda files are written from outside Emacs -- the whole command
dies with `search-failed'.  Rebuild the caches and retry once, rather than
resetting up front: a reset costs a full cold parse of every agenda file."
  (interactive)
  (condition-case nil
      (org-agenda nil "s")
    (search-failed
     (message "Stale org element cache; rebuilding and retrying...")
     (org-element-cache-reset 'all)
     (org-agenda nil "s"))))

(defun my/agenda-deadline-label ()
  "Return a deadline label for the entry at point, or nil when it has no deadline."
  (save-match-data
    (let ((deadline (org-get-deadline-time (point))))
      (and deadline (format-time-string "[DEADLINE %b %e]" deadline)))))

(defun my/org-agenda-append-deadline-labels ()
  "Append `my/agenda-deadline-label' after the item text of each agenda line.
The label is inserted before any right-aligned tags, which are then realigned.
Meant for `org-agenda-finalize-hook'."
  (let ((inhibit-read-only t))
    (save-excursion
      (goto-char (point-min))
      (while (not (eobp))
        (let* ((marker (org-get-at-bol 'org-hd-marker))
               (label (and marker
                           (org-with-point-at marker
                             (my/agenda-deadline-label)))))
          (when label
            (end-of-line)
            ;; Land right after the headline text: before the tags, and before
            ;; the alignment padding in front of them.
            (when (re-search-backward "[ \t]+:[[:alnum:]_@#%:]+:[ \t]*$"
                                      (line-beginning-position) t)
              (goto-char (match-beginning 0)))
            (skip-chars-backward " \t")
            (let ((props (copy-sequence
                          (text-properties-at (max (point-min) (1- (point)))))))
              (insert (apply #'propertize (concat " " label)
                             (plist-put props 'face 'org-upcoming-deadline))))))
        (forward-line 1))
      (org-agenda-align-tags))))

;; Custom agenda commands for inbox workflow
(setq org-agenda-custom-commands
      '(("o" "Overview"
         ((todo "WAIT|HOLD|LOOP"
                ((org-agenda-overriding-header (concat (my/agenda-overview-title) (my/agenda-overview-header) "Ongoing Things\n"))))
          (tags-todo "today"
                     ((org-agenda-overriding-header "Today\n")))
          (tags-todo "next"
                     ((org-agenda-overriding-header "Next 5 Days\n")))
          (tags-todo "soon"
                     ((org-agenda-overriding-header "Next 2 Weeks\n")))
          (todo "TODO|NEXT"
                ((org-agenda-overriding-header "Other Tasks\n")
                 (org-agenda-skip-function
                  '(org-agenda-skip-entry-if 'regexp ":today:\\|:next:\\|:soon:"))))))
        ("s" "Scheduled (next month)"
         ((agenda ""
                  ((org-agenda-overriding-header "Scheduled\n")
                   (org-agenda-span 31)
                   (org-agenda-start-day "today")
                   (org-agenda-entry-types '(:scheduled))
                   (org-agenda-show-all-dates t)
                   (org-agenda-time-grid nil)
                   (org-agenda-skip-scheduled-if-done t)
                   ;; Everything here is scheduled by construction, so the
                   ;; "Scheduled: " leader is noise.  Overdue items keep their
                   ;; "Sched.NNx: " marker.
                   (org-agenda-scheduled-leaders '("" "Sched.%2dx: "))
                   ;; Drop %c: the category is the roam daily's file name, which
                   ;; is itself a date and reads as if it were the due date.
                   (org-agenda-prefix-format '((agenda . " %i %?-12t% s")))))
          (todo "TODO|NEXT"
                ((org-agenda-overriding-header "\nUnscheduled\n")
                 (org-agenda-skip-function
                  '(org-agenda-skip-entry-if 'scheduled 'deadline)))))
         ;; General settings: finalize runs once for the whole series, so the
         ;; deadline labels have to be hooked in here rather than per block.
         ((org-agenda-finalize-hook
           (cons #'my/org-agenda-append-deadline-labels
                 org-agenda-finalize-hook))
          ;; quint-kitchen.org is the kitchen board: large, with no planning lines at
          ;; all, so it can never contribute to this view.
          (org-agenda-files
           (seq-remove (lambda (f)
                         (equal (file-name-nondirectory f) "quint-kitchen.org"))
                       (org-agenda-files)))))))

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; Here are some additional functions/macros that could help you configure Doom:
;;
;; - `load!' for loading external *.el files relative to this one
;; - `use-package!' for configuring packages
;; - `after!' for running code after a package has loaded
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.
(setq user-full-name "Gabriela Moreira")

(after! ox-html
  (load-file "~/org/org-thtml/ox-thtml.el")
  (require 'ox-thtml))

(after! ox-html
  (require 'ox-html-stable-ids)
  (org-html-stable-ids-add)
  (setq org-html-stable-ids t))

(setq shell-file-name (executable-find "bash"))

(add-hook 'org-mode-hook #'mixed-pitch-mode)
(add-hook 'org-mode-hook (lambda ()
  (flyspell-mode -1)
  (corfu-mode -1)))

(setq mouse-wheel-scroll-amount '(4))
(setq mouse-wheel-progressive-speed nil)

;; The notched wheel sends whole 4-line steps; animate each one instead of
;; jumping. The default factor of 2.0 would double the distance per notch.
(pixel-scroll-precision-mode 1)
(setq pixel-scroll-precision-interpolation-factor 1.0)

(defvar my/scroll-gc-timer nil)
(defvar my/scroll-gc-percentage nil)

(defun my/scroll-defer-gc (&rest _)
  "Hold off garbage collection until the wheel has rested for a second.
An animated notch redraws about 16 frames and allocates about 3 MB, so
gcmh's 64 MB threshold would otherwise freeze the scroll for 100+ ms
every 20 notches."
  (unless my/scroll-gc-timer
    (setq my/scroll-gc-percentage gc-cons-percentage
          gc-cons-percentage 4.0
          my/scroll-gc-timer
          (run-with-idle-timer 1 nil (lambda ()
                                       (setq gc-cons-percentage my/scroll-gc-percentage
                                             my/scroll-gc-timer nil))))))

(advice-add #'pixel-scroll-precision :before #'my/scroll-defer-gc)

(server-start)
(require 'org-tempo)

(defun my/org-reload ()
  "Revert all org agenda buffers from disk and refresh agenda."
  (interactive)
  (dolist (file (org-agenda-files))
    (when-let ((buf (find-buffer-visiting file)))
      (with-current-buffer buf
        (revert-buffer t t t)
        ;; Reverting with PRESERVE-MODES skips `org-mode' re-init, so the
        ;; element cache is never rebuilt for the replaced text.  A stale
        ;; cache makes `org-agenda-get-scheduled' fail with
        ;; "Search failed: \\<SCHEDULED: *<...".
        (when (fboundp 'org-element-cache-reset)
          (org-element-cache-reset)))))
  (org-roam-db-sync)
  (when (fboundp 'org-agenda-redo-all)
    (org-agenda-redo-all t))
  (message "Org reloaded."))

(setq org-agenda-time-grid (quote ((daily today require-timed)
                                   (700
                                    800
                                    900
                                    1100
                                    1200
                                    1300
                                    1400
                                    1500
                                    1600
                                    1700
                                    1800
                                    1900
                                    2000
                                    2100
                                    2200
                                    2300)
                                   "......"
                                   "-----------------------------------------------------"
                                   )))

(add-to-list 'auto-mode-alist '("\\.trello$" . org-mode))
(add-hook 'org-mode-hook
          (lambda ()
            (let ((filename (buffer-file-name (current-buffer))))
              (when (and filename (string= "trello" (file-name-extension filename)))
                (org-trello-mode)))))

(add-to-list 'org-babel-load-languages '(ledger . t))
(with-eval-after-load 'ox-latex
  (setq org-latex-inputenc-alist '(("utf8" . "utf8x")))
  (add-to-list 'org-latex-classes
               '("acm"
                 "\\documentclass[sigconf]{acmart}"
                 ("\\section{%s}" . "\\section*{%s}")
                 ("\\subsection{%s}" . "\\subsection*{%s}")
                 ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                 ("\\paragraph{%s}" . "\\paragraph*{%s}")
                 ("\\subparagraph{%s}" . "\\subparagraph*{%s}")))
  (add-to-list 'org-latex-classes
               '("springer"
                 "\\documentclass[runningheads]{llncs}"
                 ("\\section{%s}" . "\\section*{%s}")
                 ("\\subsection{%s}" . "\\subsection*{%s}")
                 ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                 ("\\paragraph{%s}" . "\\paragraph*{%s}")
                 ("\\subparagraph{%s}" . "\\subparagraph*{%s}")))
  (add-to-list 'org-latex-classes
               '("einfart"
                 "\\documentclass{einfart}"
                 ("\\section{%s}" . "\\section*{%s}")
                 ("\\subsection{%s}" . "\\subsection*{%s}")
                 ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                 ("\\paragraph{%s}" . "\\paragraph*{%s}")
                 ("\\subparagraph{%s}" . "\\subparagraph*{%s}")))
  (add-to-list 'org-latex-classes
               '("abntex2"
                 "\\documentclass[12pt, openright, oneside, a4paper, chapter=TITLE, section=TITLE, english]{abntex2}"
                 ("\\chapter{%s}" . "\\chapter*{%s}")
                 ("\\section{%s}" . "\\section*{%s}")
                 ("\\subsection{%s}" . "\\subsection*{%s}")
                 ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                 ("\\subsubsubsection{%s}" . "\\subsubsubsection*{%s}")
                 ("\\subsubsubsubsection{%s}" . "\\subsubsubsubsection*{%s}")
                 ("\\paragraph{%s}" . "\\paragraph*{%s}")
                 ("\\subparagraph{%s}" . "\\subparagraph*{%s}")))
  (add-to-list 'org-latex-classes
               '("bugarela-article"
                 "\\documentclass[11pt]{article}"
                 ("\\section{%s}" . "\\section*{%s}")
                 ("\\subsection{%s}" . "\\subsection*{%s}")
                 ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                 ("\\subsubsubsection{%s}" . "\\subsubsubsection*{%s}")
                 ("\\subsubsubsubsection{%s}" . "\\subsubsubsubsection*{%s}")
                 ("\\paragraph{%s}" . "\\paragraph*{%s}")
                 ("\\subparagraph{%s}" . "\\subparagraph*{%s}"))))


(add-to-list 'org-file-apps
             '("\\.pdf\\'" . emacs))

(eval-after-load "org-present"
  '(progn
     (add-hook 'org-present-mode-hook
               (lambda ()
                 (org-present-big)
                 (org-present-hide-cursor)
                 (visual-line-mode)
                 (org-present-read-only)))
     (add-hook 'org-present-mode-quit-hook
               (lambda ()
                 (org-present-small)
                 (visual-line-mode)
                 (org-present-show-cursor)
                 (org-present-read-write)))))

(custom-set-faces '(flycheck-duplicate ((t (:underline '(:style line)))))
                  '(flycheck-incorrect ((t (:underline '(:style line)))))
                  '(flycheck-error ((t (:underline '(:style line)))))
                  '(flycheck-warning ((t (:underline '(:style line)))))
                  '(flycheck-info ((t (:background nil :foreground nil :underline '(:style line))))))

(defun json-delete-value ()
  "Delete the sexp at point."
  (interactive)
  (let ((syntax (syntax-ppss)) symbol)
    (cond
     ((nth 4 syntax) nil)               ; inside a comment
     ((nth 3 syntax)                    ; inside a string
      (goto-char (nth 8 syntax))
      (when (save-excursion (forward-sexp) (skip-chars-forward "[:space:]") (eq (char-after) ?:))
        ;; sexp is an object key, so we nullify the entire object
        (goto-char (nth 1 syntax)))
      (kill-sexp))
     ((setq symbol (bounds-of-thing-at-point 'symbol))
      (cond
       ((looking-at-p "null"))
       ((save-excursion (skip-chars-backward "[0-9.]") (looking-at json-mode-number-re))
        (kill-region (match-beginning 0) (match-end 0)))
       (t (kill-region (car symbol) (cdr symbol)))))
     ((< 0 (nth 0 syntax))
      (goto-char (nth 1 syntax))
      (kill-sexp))
     (t nil))))

(use-package! pinentry
  :init (setq epg-pinentry-mode `loopback)
  (pinentry-start))

(with-eval-after-load 'evil
  (scroll-on-jump-advice-add evil-undo)
  (scroll-on-jump-advice-add evil-redo)
  (scroll-on-jump-advice-add evil-jump-item)
  (scroll-on-jump-advice-add evil-jump-forward)
  (scroll-on-jump-advice-add evil-jump-backward)
  (scroll-on-jump-advice-add evil-ex-search-next)
  (scroll-on-jump-advice-add evil-ex-search-previous)
  (scroll-on-jump-advice-add evil-forward-paragraph)
  (scroll-on-jump-advice-add evil-backward-paragraph))

(with-eval-after-load 'goto-chg
  (scroll-on-jump-advice-add goto-last-change)
  (scroll-on-jump-advice-add goto-last-change-reverse))

(load! "org-dictation")
(load! "write-on")
(load! "writing")
(load! "voice-edit")
(add-hook 'org-mode-hook (lambda () (write-on-mode 1)))
(add-hook 'org-mode-hook #'writing-maybe-enable)
(map! :map write-on-mode-map
      :localleader
      (:prefix ("w" . "writing")
       :desc "Suggest alternatives" "g" #'write-on-generate
       :desc "Suggest with instructions" "G" #'write-on-generate-directed
       :desc "Browse alternatives" "c" #'write-on-choose
       :desc "Add your own wording" "a" #'write-on-add
       :desc "Move text to overflow" "s" #'write-on-stash
       :desc "Keep only this wording" "f" #'write-on-flatten
       :desc "Stop generating" "x" #'write-on-cancel
       :desc "Approve at point" "y" #'writing-accept
       :desc "Approve region or subtree" "Y" #'writing-accept-all
       :desc "Reject at point" "n" #'writing-reject
       :desc "Next to review" "j" #'writing-next
       :desc "Previous to review" "k" #'writing-previous
       :desc "Toggle writing file" "w" #'writing-toggle))

;; Doom scopes :desc to a major mode, so minor-mode maps need command labels.
(after! which-key
  (dolist (entry '((write-on-generate . "Suggest alternatives")
                   (write-on-generate-directed . "Suggest with instructions")
                   (write-on-choose . "Browse alternatives")
                   (write-on-add . "Add your own wording")
                   (write-on-stash . "Move text to overflow")
                   (write-on-flatten . "Keep only this wording")
                   (write-on-cancel . "Stop generating")
                   (write-on-edit-finish . "Finish draft and suggest")
                   (write-on-edit-cancel . "Cancel alternative draft")
                   (writing-accept . "Approve at point")
                   (writing-accept-all . "Approve region or subtree")
                   (writing-reject . "Reject at point")
                   (writing-next . "Next to review")
                   (writing-previous . "Previous to review")
                   (writing-toggle . "Toggle writing file")))
    (add-to-list 'which-key-replacement-alist
                 (cons (cons nil (concat "\\`" (regexp-quote (symbol-name (car entry))) "\\'"))
                       (cons nil (cdr entry))))))
(map! :map write-on-edit-mode-map
      :localleader
      (:prefix ("w" . "writing alternatives")
       :desc "Finish draft and suggest" "c" #'write-on-edit-finish
       :desc "Cancel alternative draft" "k" #'write-on-edit-cancel))
(global-set-key (kbd "<f8>") #'write-on-dictation-toggle)
(global-set-key (kbd "S-<f8>") #'my/org-dictation-cancel)
(global-set-key (kbd "C-<f8>") #'my/voice-edit-toggle)
(global-set-key (kbd "C-S-<f8>") (cmd! (my/voice-edit-finish t)))
;; Wispr Flow inserts its transcript by putting it on the clipboard and pressing
;; C-v, so C-v pastes in insert state.
(map! :i "C-v" #'yank)

(global-set-key (kbd "<269025093>") "λ")
(map! :leader
      (:prefix-map ("a" . "custom")
       :desc "Agenda overview (zen)" "o" #'my/org-agenda-overview-zen
       :desc "Scheduled (next month)" "a" #'my/org-agenda-scheduled
       :desc "Find definition" "d" #'xref-find-definitions-other-window
       :desc "Open spec" "s" #'projectile-find-implementation-or-test-other-window
       :desc "Voice comment: start/stop" "v" #'my/org-dictation-toggle
       :desc "Voice comment: cancel" "V" #'my/org-dictation-cancel
       :desc "Yank relative path" "y" #'(lambda () (interactive) (kill-new (file-relative-name buffer-file-name (projectile-project-root))))
       :desc "Delete JSON value" "k" #'json-delete-value
       :desc "Cite with org-ref" "c" #'org-ref-insert-link
       :desc "Open Majustu" "j" #'majutsu
       ; :desc "Zoom transient state" "z" #'+hydra/text-zoom/body
       ; :desc "BibTeX transient state" "b" #'org-ref-bibtex-hydra/body
       :desc "Org preset" "p" #'org-present))

(setq doom-unreal-buffer-functions '(minibufferp))

(setq go-projectile-tools
      '((gocode    . "github.com/mdempsky/gocode")
        (golint    . "golang.org/x/lint/golint")
        (godef     . "github.com/rogpeppe/godef")
        (errcheck  . "github.com/kisielk/errcheck")
        (godoc     . "golang.org/x/tools/cmd/godoc")
        (gogetdoc  . "github.com/zmb3/gogetdoc")
        (goimports . "golang.org/x/tools/cmd/goimports")
        (gorename  . "golang.org/x/tools/cmd/gorename")
        (gomvpkg   . "golang.org/x/tools/cmd/gomvpkg")
        (guru      . "golang.org/x/tools/cmd/guru")))

(defun my-go-mode-hook ()
                                        ; Use goimports instead of go-fmt
  (setq gofmt-command "goimports")
                                        ; Call Gofmt before saving
  (add-hook 'before-save-hook 'gofmt-before-save)
                                        ; Customize compile command to run go build
  (if (not (string-match "go" compile-command))
      (set (make-local-variable 'compile-command)
           "go build -v && go test -v && go vet"))
                                        ; Godef jump key binding
  (local-set-key (kbd "M-.") 'godef-jump)
  (local-set-key (kbd "M-*") 'pop-tag-mark)
  )
(add-hook 'go-mode-hook 'my-go-mode-hook)

(defun my-dnd-func (event)
  (interactive "e")
  (goto-char (nth 1 (event-start event)))
  (x-focus-frame nil)
  (let* ((payload (car (last event)))
         (type (car payload))
         (fname (cadr payload))
         (img-regexp "\\(png\\|jp[e]?g\\)\\>"))
    (cond
     ;; insert image link
     ((and  (eq 'drag-n-drop (car event))
            (eq 'file type)
            (string-match img-regexp fname))
      (insert (format "[[%s]]" fname))
      (org-display-inline-images t t))
     ;; insert image link with caption
     ((and  (eq 'C-drag-n-drop (car event))
            (eq 'file type)
            (string-match img-regexp fname))
      (insert "#+ATTR_ORG: :width 300\n")
      (insert (concat  "#+CAPTION: " (read-input "Caption: ") "\n"))
      (insert (format "[[%s]]" fname))
      (org-display-inline-images t t))
     ;; C-drag-n-drop to open a file
     ((and  (eq 'C-drag-n-drop (car event))
            (eq 'file type))
      (find-file fname))
     ((and (eq 'M-drag-n-drop (car event))
           (eq 'file type))
      (insert (format "[[attachfile:%s]]" fname)))
     ;; regular drag and drop on file
     ((eq 'file type)
      (insert (format "[[%s]]\n" fname)))
     (t
      (error "I am not equipped for dnd on %s" payload)))))

(define-key org-mode-map (kbd "<drag-n-drop>") 'my-dnd-func)
(define-key org-mode-map (kbd "<C-drag-n-drop>") 'my-dnd-func)
(define-key org-mode-map (kbd "<M-drag-n-drop>") 'my-dnd-func)

(add-to-list 'org-babel-tangle-lang-exts '("tla"))
(defconst org-babel-header-args:tla '(module . :any)
  "TLA-specific header arguments.")

(defun org-babel-execute:tla (body params)
  "Converts TLA block to TeX using tla2tex"
  (let* ((base-name (concat (file-name-directory buffer-file-name) "exported-org-files/" (file-name-base buffer-file-name) "-tla-tex"))
         (tla-file (concat base-name ".tla"))
         (my-tex-file (concat base-name ".tex"))
         (command (concat "tlatex" " -latexCommand pdflatex " (org-babel-process-file-name tla-file)))
         (module (string= "yes" (cdr (assq :module params))))
         (figure (not (string= "no" (cdr (assq :figure params)))))
         (caption (cdr (assq :caption params)))
         (label (cdr (assq :label params)))
         (preserve-indentp org-src-preserve-indentation)
         indentation)
    (with-temp-file tla-file
      (if module
          (insert body)
        (insert (format "----------------------------- MODULE OB -----------------------------\n%s\n=============================================================================" body)))
      (write-file tla-file)
      (org-babel-eval command ""))
    (with-temp-buffer
      (insert-file-contents my-tex-file)
      (search-forward "\\bottombar\\")
      (beginning-of-line)
      (if module (progn (forward-line 1) (kill-line 1)) (kill-line 2))
      (goto-char (point-min))
      (search-forward "\n\\tlatex\n")
      (unless module (kill-line 1))
      (setq results (concat
                     (if figure "\\begin{figure}[style=boxed]\\begin{minipage}{\\columnwidth}" "\\medskip")
                     "\\begin{tlatex}\n"
                     (delete-and-extract-region (point) (point-max))
                     "\\end{tlatex}\n"
                     (if figure (format "\\caption{%s}" caption))
                     (if figure (format "\\label{%s}" label))
                     (if figure "\\end{minipage}\\end{figure}" "\\medskip"))))
    (delete-file tla-file)
    (delete-file my-tex-file)
    results))
(provide 'ob-tla)

(fset 'evil-visual-update-x-selection 'ignore)

(setq org_notes "~/MEGA/org/roam"
      deft-directory org_notes
      org-roam-directory org_notes)

(use-package deft
  :commands deft
  :init
  (setq deft-default-extension "org"
        ;; de-couples filename and note title:
        deft-use-filename-as-title nil
        deft-use-filter-string-for-filename t
        ;; disable auto-save
        deft-auto-save-interval -1.0
        ;; converts the filter string into a readable file-name using kebab-case:
        deft-file-naming-rules
        '((noslash . "-")
          (nospace . "-")
          (case-fn . downcase)))
  :config
  (add-to-list 'deft-extensions "tex")
  )

(use-package org-ref
  :config
  (setq
   org-ref-completion-library 'org-ref-ivy-cite
   org-ref-get-pdf-filename-function 'org-ref-get-pdf-filename-helm-bibtex
   org-ref-default-bibliography (list "~/udesc/mestrado/MEP/pbs/acm.bib" "~/udesc/mestrado/MEP/pbs/wos.bib" "~/udesc/mestrado/sblp2021/main.bib")
   org-ref-bibliography-notes org_notes
   org-ref-note-title-format "* TODO %y - %t\n :PROPERTIES:\n  :Custom_ID: %k\n  :NOTER_DOCUMENT: %F\n :ROAM_KEY: cite:%k\n  :AUTHOR: %9a\n  :JOURNAL: %j\n  :YEAR: %y\n  :VOLUME: %v\n  :PAGES: %p\n  :DOI: %D\n  :URL: %U\n :END:\n\n"
   org-ref-notes-directory org_notes
   org-ref-notes-function 'orb-edit-notes
   ))

;; Since the org module lazy loads org-protocol (waits until an org URL is
;; detected), we can safely chain `org-roam-protocol' to it.
(use-package org-roam-protocol
  :after org-protocol)

(use-package org-roam-bibtex
  :after (org-roam)
  :hook (org-roam-mode . org-roam-bibtex-mode)
  :config
  (setq orb-preformat-keywords
        '("=key=" "citekey" "title" "url" "file" "author-or-editor" "keywords"))
  (setq orb-templates
        '(("r" "ref" plain (function org-roam-capture--get-point)
           "" :file-name "${=key=}" :head "#+TITLE: ${=key=}: ${title}
#+ROAM_KEY: ${ref}
#+ROAM_TAGS:
Time-stamp: <>
- tags :: ${keywords}

* ${title}
  :PROPERTIES:
  :Custom_ID: ${=key=}
  :URL: ${url}
  :AUTHOR: ${author-or-editor}
  :NOTER_DOCUMENT: ~/udesc/mestrado/MEP/pbs/pdfs/${=key=}.pdf
  :NOTER_PAGE:
  :END:
" :unnarrowed t)))
  (setq bibtex-completion-notes-template-multiple-files orb-templates))

(setq org-roam-capture-templates
      '(
        ("i" "informal" plain "%?"
         :target (file+head "informal/gabriela/%<%Y%m%d%H%M%S>-${slug}.org"
                            "#+title: ${title}\n") :unnarrowed t)
        ("u" "udesc" plain "%?"
         :target (file+head "udesc/%<%Y%m%d%H%M%S>-${slug}.org"
                            "#+title: ${title}\n") :unnarrowed t)
        ("p" "personal" plain "%?"
         :target (file+head "personal/%<%Y%m%d%H%M%S>-${slug}.org"
                            "#+title: ${title}\n") :unnarrowed t)
        ;; ("b" "research" plain (file "~/Documents/roam/study/templates/research.org")
        ;;  :target (file+head "study/%<%Y%m%d%H%M%S>-${slug}.org"
        ;;                     "#+title: ${title}\n") :unnarrowed t)
        )
      )

;; Voice notes: Shift+Caps Lock in xmonad, or the controller's right bumper,
;; opens this frame, and Wispr Flow's push-to-talk then types the dictation
;; into it. The controller's A and B buttons call `my/capture-frame-finish'.

;; Declared special so that the `let' in `my/voice-note' binds them
;; dynamically even before Doom's capture code and org-roam-dailies load.
(defvar +org-capture-fn)
(defvar org-roam-dailies-capture-templates)

(defun my/voice-note ()
  "Open a floating capture frame for a voice note in today's daily note."
  (let ((+org-capture-fn (lambda () (org-roam-dailies-capture-today nil "v")))
        (org-roam-dailies-capture-templates
         '(("v" "voice note" entry "* Voice note %<%H:%M>\n%?"
            :target (file+head "%<%Y-%m-%d>.org" "#+title: %<%Y-%m-%d>\n")))))
    (+org-capture/open-frame)))

(defun my/capture-frame-finish (&optional abort)
  "Save the capture in the floating capture frame, or discard it when ABORT.
Does nothing when no capture frame is open, so a controller button can call
it from any window."
  (dolist (frame (frame-list))
    (with-selected-frame frame
      (when (+org-capture-frame-p)
        (with-current-buffer (window-buffer)
          (if abort (org-capture-kill) (org-capture-finalize)))))))

(use-package org-noter
  :after (:any org pdf-view)
  :config
  (setq
   ;; The WM can handle splits
   org-noter-notes-window-location 'other-frame
   ;; Please stop opening frames
   org-noter-always-create-frame nil
   ;; I want to see the whole file
   org-noter-hide-other nil
   ;; Everything is relative to the main notes file
   org-noter-notes-search-path (list org_notes)
   )
  )

(add-to-list 'ispell-skip-region-alist '("#\\+begin_src". "#\\+end_src"))
(add-to-list 'ispell-skip-region-alist '("\\begin{algorithm}". "\\end{algorithm}"))

;; Translate *bold* to \textbf in beamer
(defun my-beamer-bold (contents backend info)
  (when (eq backend 'beamer)
    (replace-regexp-in-string "\\`\\\\[A-Za-z0-9]+" "\\\\textbf" contents)))

(add-to-list 'org-export-filter-bold-functions 'my-beamer-bold)

;; Translate /italic/ to \textit in beamer
(defun my-beamer-italic (contents backend info)
  (when (eq backend 'beamer)
    (replace-regexp-in-string "\\`\\\\[A-Za-z0-9]+" "\\\\textit" contents)))

(add-to-list 'org-export-filter-italic-functions 'my-beamer-italic)

;; Use omnisharp from PATH if available
(when-let ((omnisharp-path (executable-find "omnisharp")))
  (setq omnisharp-server-executable-path omnisharp-path))

(defun dw/org-present-prepare-slide ()
  (org-overview)
  (org-show-entry)
  (org-show-children))

(defun dw/org-present-hook ()
  (setq-local face-remapping-alist '((default (:height 1.5) variable-pitch)
                                     (header-line (:height 4.5) variable-pitch)
                                     (org-document-title (:height 1.75) org-document-title)
                                     (org-code (:height 1.55) org-code)
                                     (org-verbatim (:height 1.55) org-verbatim)
                                     (org-block (:height 1.25) org-block)
                                     (org-block-begin-line (:height 0.7) org-block)))
  (setq header-line-format " ")
  (org-appear-mode -1)
  (org-display-inline-images)
  (dw/org-present-prepare-slide))

(defun dw/org-present-quit-hook ()
  (setq-local face-remapping-alist '((default variable-pitch default)))
  (setq header-line-format nil)
  (org-present-small)
  (org-remove-inline-images)
  (org-appear-mode 1))

(defun dw/org-present-prev ()
  (interactive)
  (org-present-prev)
  (dw/org-present-prepare-slide))

(defun dw/org-present-next ()
  (interactive)
  (org-present-next)
  (dw/org-present-prepare-slide)
  (when (fboundp 'live-crafter-add-timestamp)
    (live-crafter-add-timestamp (substring-no-properties (org-get-heading t t t t)))))

(use-package org-present
  :bind (:map org-present-mode-keymap
              ("C-c C-j" . dw/org-present-next)
              ("C-c C-k" . dw/org-present-prev))
  :hook ((org-present-mode . dw/org-present-hook)
         (org-present-mode-quit . dw/org-present-quit-hook)))

(load-file "~/projects/quint/editor-plugins/emacs/quint-mode.el")
(require 'quint-mode)
(add-to-list 'auto-mode-alist '("\\.qnt" . quint-mode))

;; Quint: Eglot + quint-language-server. Register and start only after eglot is loaded.
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               (cons 'quint-mode
                     (lambda (&optional _interactive)
                       (if (executable-find "quint-language-server")
                           '("quint-language-server" "--stdio")
                         '("npx" "-y" "@informalsystems/quint-language-server" "--stdio")))))
  (add-hook 'quint-mode-hook #'my/quint-eglot-ensure))

(defun my/quint-eglot-ensure ()
  "Start Eglot for Quint, deferred so buffer and server list are ready."
  (when buffer-file-name
    (run-with-idle-timer
     0 nil
     (lambda ()
       (when (and (buffer-live-p (current-buffer))
                  (derived-mode-p 'quint-mode)
                  (not (eglot--managed-p (current-buffer))))
         (eglot-ensure))))))

(add-hook 'typescript-ts-mode-hook 'prettier-mode)

(defun my-haskell-mode-hook ()
  (hindent-mode)
  ;; (add-hook 'before-save-hook 'hindent-reformat-buffer)
  (eglot-ensure))
(add-hook 'haskell-mode-hook 'my-haskell-mode-hook)

;; Copilot disabled. Uncomment to re-enable inline completion in prog-mode.
;; (use-package! copilot
;;   :hook (prog-mode . copilot-mode)
;;   :bind (:map copilot-completion-map
;;               ("<tab>" . 'copilot-accept-completion)
;;               ("<backtab>" . 'copilot-accept-completion)
;;               ("TAB" . 'copilot-accept-completion)
;;               ("C-TAB" . 'copilot-accept-completion-by-word)
;;               ("C-<tab>" . 'copilot-accept-completion-by-word)))

;; (setq copilot-server-executable "/home/gabriela/.npm/bin/copilot-language-server")

(add-to-list 'default-frame-alist '(internal-border-width . 20))
(custom-set-faces
 `(vertical-border ((t (:background nil))))
 `(mode-line ((t (:background nil))))
 `(fringe ((t (:background nil)))))

;; Eglot: no file watchers, rely on project root (Projectile/VC).
(after! eglot
  (setq eglot-autoshutdown t))

;; Strip :cancel-on-quit from jsonrpc-request (eglot passes it but jsonrpc no longer accepts it).
(with-eval-after-load 'jsonrpc
  (defun my/jsonrpc-request-strip-cancel-on-quit (orig connection method params &rest args)
    (let ((filtered
           (cl-loop for (k v) on args by #'cddr
                    unless (eq k :cancel-on-quit) collect k and collect v)))
      (apply orig connection method params filtered)))
  (advice-add #'jsonrpc-request :around #'my/jsonrpc-request-strip-cancel-on-quit))

;; Rust: Flycheck-only diagnostics (no Eglot/Flymake), keep Eglot for navigation/completion.
(after! rust-mode
  (setq-local flycheck-checker 'rust-cargo)
  (setq-local eglot-stay-out-of '(flymake)))

(use-package yasnippet
  :ensure
  :config
  (yas-reload-all)
  (add-hook 'prog-mode-hook 'yas-minor-mode)
  (add-hook 'text-mode-hook 'yas-minor-mode))

;; Export org files to a different directory to avoid mess
(defun org-export-output-file-name-modified (orig-fun extension &optional subtreep pub-dir)
  (unless pub-dir
    (setq pub-dir "exported-org-files")
    (unless (file-directory-p pub-dir)
      (make-directory pub-dir)))
  (apply orig-fun extension subtreep pub-dir nil))
(advice-add 'org-export-output-file-name :around #'org-export-output-file-name-modified)

(setq org-latex-pdf-process '("bash -c 'rm -f %b.log; pdflatex -interaction nonstopmode -output-directory %o %f; while (grep -e \"Rerun .* cross-references\" %o/%b.log > /dev/null); do rm -f %b.log; pdflatex -interaction nonstopmode -output-directory %o %f; done'"))

(setq org-cite-export-processors nil);;'((t . (csl "~/MEGA/org/roam/udesc/exported-org-files/abntex2.cls"))))
(setq org-export-allow-bind-keywords t)
(require 'ox-extra)
(ox-extras-activate '(ignore-headlines))

;; https://zzamboni.org/post/beautifying-org-mode-in-emacs/
(setq org-hide-emphasis-markers t)
(font-lock-add-keywords 'org-mode
                        '(("^ *\\([-]\\) "
                           (0 (prog1 () (compose-region (match-beginning 1) (match-end 1) "•"))))))

(add-hook 'org-mode-hook 'visual-line-mode)

;; Wrap text inside the cells of tables too wide for the window, instead of
;; letting `visual-line-mode' break their rows.
(use-package! org-table-wrap
  :hook (org-mode . org-table-wrap-mode)
  :config
  ;; Tables are fixed-pitch under `mixed-pitch-mode', so nearly the whole
  ;; window width is safe to use.
  (setq org-table-wrap-width-fraction 0.95)

  ;; The package counts widths in the frame's character width and checks the
  ;; fit on lines that `visual-line-mode' has already wrapped, so under zen's
  ;; text scaling it draws tables wider than the window. Count in table
  ;; characters of this buffer instead.
  (defun my/org-table-wrap-char-scale ()
    "Canonical columns taken by one `org-table' character in this buffer."
    (/ (string-pixel-width (propertize "0000000000" 'face 'org-table) (current-buffer))
       10.0 (frame-char-width)))
  (defun my/org-table-wrap-available-width (fn &optional pos)
    (floor (/ (funcall fn pos) (my/org-table-wrap-char-scale))))
  (defun my/org-table-wrap-table-width (beg end)
    (save-excursion
      (goto-char beg)
      (let ((widest 0))
        (while (< (point) end)
          (setq widest (max widest (string-width (buffer-substring (pos-bol) (pos-eol)))))
          (forward-line 1))
        widest)))
  (advice-add 'org-table-wrap--available-width :around #'my/org-table-wrap-available-width)
  (advice-add 'org-table-wrap--table-width :override #'my/org-table-wrap-table-width)

  ;; Its pixel check redisplays in the middle of wrapping a table. That
  ;; redisplay applies zen's margins and wraps the table again at the right
  ;; width, and then the outer call finishes with the wider table it measured
  ;; before the margins. Counting in table characters already makes the table
  ;; fit, so skip the check.
  (defun my/org-table-wrap-fit-display (rows col-widths &rest _)
    (org-table-wrap--build-display-string rows col-widths))
  (advice-add 'org-table-wrap--fit-display :override #'my/org-table-wrap-fit-display)

  ;; The package hides the table text and shows the wrapped table as a
  ;; `before-string'. Emacs draws that string twice when the hidden text holds
  ;; `display' properties, such as org-modern's table bars, and the hidden
  ;; table is skipped when the package rescans after a resize. Replace the
  ;; table text with a `display' overlay instead. The overlay's display string
  ;; takes its base face from the table's first `|', which org-modern draws as
  ;; an inverse-video bar, so the overlay turns inverse video off.
  (defun my/org-table-wrap-display-overlay (beg end display-string)
    (org-table-wrap--remove-overlay-at beg end)
    (let ((ov (make-overlay beg (if (eq (char-before end) ?\n) (1- end) end))))
      (overlay-put ov 'display display-string)
      (overlay-put ov 'face '(:inverse-video nil))
      (overlay-put ov 'org-table-wrap t)
      (overlay-put ov 'evaporate t)
      (push (org-table-wrap--make-overlay-entry beg end ov) org-table-wrap--overlays)))
  (advice-add 'org-table-wrap--apply-overlay :override #'my/org-table-wrap-display-overlay))

;; Read Org files in zen: centered, with bigger text. Only file buffers, since
;; Org also runs its mode hook in temporary buffers for export and parsing.
(add-hook 'org-mode-hook (lambda () (when buffer-file-name (writeroom-mode 1))))

(add-hook 'org-mode-hook #'org-inline-pdf-mode)
(defun org-include-img-from-pdf (&rest _)
  "Convert pdf files to image files in org-mode bracket links.

    # ()convertfrompdf:t # This is a special comment; tells that the upcoming
                         # link points to the to-be-converted-to file.
    # If you have a foo.pdf that you need to convert to foo.png, use the
    # foo.png file name in the link.
    [[./foo.png]]
"
  (interactive)
  (if (executable-find "convert")
      (save-excursion
        (goto-char (point-min))
        (while (re-search-forward "^[ \t]*#\\s-+()convertfrompdf\\s-*:\\s-*t"
                                  nil :noerror)
          ;; Keep on going to the next line till it finds a line with bracketed
          ;; file link.
          (while (progn
                   (forward-line 1)
                   (not (looking-at org-bracket-link-regexp))))
          ;; Get the sub-group 1 match, the link, from `org-bracket-link-regexp'
          (let ((link (match-string-no-properties 1)))
            (when (stringp link)
              (let* ((imgfile (expand-file-name link))
                     (pdffile (expand-file-name
                               (concat (file-name-sans-extension imgfile)
                                       "." "pdf")))
                     (cmd (concat "convert -density 300 -quality 300 -crop -0-1500 -trim "
                                  pdffile " " imgfile)))
                (when (and (file-readable-p pdffile)
                           (file-newer-than-file-p pdffile imgfile))
                  ;; This block is executed only if pdffile is newer than
                  ;; imgfile or if imgfile does not exist.
                  (shell-command cmd)
                  (message "%s" cmd)))))))
    (user-error "`convert' executable (part of Imagemagick) is not found")))
(defun my/org-include-img-from-pdf-before-save ()
  "Execute `org-include-img-from-pdf' just before saving the file."
  (add-hook 'before-save-hook #'org-include-img-from-pdf nil :local))
(add-hook 'org-mode-hook #'my/org-include-img-from-pdf-before-save)

(add-to-list 'org-entities-user '("faTrafficLight" "\\faTrafficLight[]" nil "<i class=\"fa fa-traffic-light\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faBulb" "\\faLightbulb[regular]" nil "<i class=\"fa-regular fa-lightbulb\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faProjectDiagram" "\\faProjectDiagram[]" nil "<i class=\"fa fa-project-diagram\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faNotEqual" "\\faNotEqual[]" nil "<i class=\"fa fa-not-equal\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faClock" "\\faClock[regular]" nil "<i class=\"fa-regular fa-clock\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faRoute" "\\faRoute[]" nil "<i class=\"fa fa-route\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faUserGraduate" "\\faUserGraduate[]" nil "<i class=\"fa fa-user-graduate\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faDice" "\\faDice[]" nil "<i class=\"fa fa-dice\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faLaptop" "\\faLaptop[]" nil "<i class=\"fa fa-laptop\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faUserEdit" "\\faUserEdit[]" nil "<i class=\"fa fa-user-edit\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faThumbsUp" "\\faThumbsUp[regular]" nil "<i class=\"fa-regular fa-thumbs-up\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faThumbsDown" "\\faThumbsDown[regular]" nil "<i class=\"fa-regular fa-thumbs-down\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faHandLizard" "\\faHandLizard[regular]" nil "<i class=\"fa-regular fa-hand-lizard\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faTasks" "\\faTasks[]" nil "<i class=\"fa fa-tasks\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faSync" "\\faSync[]" nil "<i class=\"fa fa-sync\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faBomb" "\\faBomb[]" nil "<i class=\"fa fa-bomb\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faSearch" "\\faSearch[]" nil "<i class=\"fa fa-search\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faBug" "\\faBug[]" nil "<i class=\"fa fa-bug\"></i>" "" "" ""))

(add-to-list 'org-entities-user '("faCircle" "\\faCircle[regular]" nil "<i class=\"fa-regular fa-circle\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faWrench" "\\faWrench[regular]" nil "<i class=\"fa-solid fa-wrench\"></i>" "" "" ""))
(add-to-list 'org-entities-user '("faDollarSign" "\\faDollarSign" nil "<i class=\"fa fa-dollar-sign\"></i>" "" "" ""))

(defun bugarela/org-publish-sitemap (title list)
  "Default site map, as a string.
TITLE is the title of the site map.  LIST is an internal
representation for the files to include, as returned by
`org-list-to-lisp'.  PROJECT is the current project."
  (concat "#+TITLE: " title "\n\n"
          (bugarela/org-list-to-org list)))

(defun bugarela/org-list-to-org (list &optional params)
  "Convert LIST into an Org plain list.
LIST is as returned by `org-list-parse-list'.  PARAMS is a property list
with overruling parameters for `org-list-to-generic'."
  (let* ((make-item
          (lambda (_type depth &optional c)
            (concat (if (eq depth 1) "* " "- ")
                    (and c (format "[@%d] " c)))))
         (defaults
          (list :istart make-item
                :icount make-item
                :ifmt (lambda (_type contents)
                        (replace-regexp-in-string "\n" "\n  " contents))
                :dtend " :: "
                :cbon "[X] "
                :cboff "[ ] "
                :cbtrans "[-] ")))
    (org-list-to-generic list (org-combine-plists defaults params))))

(require 'tla-input)
(add-hook 'tla-mode-hook 'setup-tla-input)

(use-package! lilypond-mode
  :mode ("\\.ly\\'" "\\.ily\\'"))

(add-to-list 'auto-mode-alist '("\\.mdx" . markdown-mode))

(after! markdown-mode
  (setq markdown-fontify-code-blocks-natively t))

(use-package ox-typst
  :after org)

(setq shell-file-name (executable-find
      "bash"))

(setq LaTeX-command "xelatex")

;; Avoid issues with BEAMER: \end{frame} in org-mode beamer export
(setq org-beamer-frame-environment "frame")

(setq org-latex-listings-options '(("numbers" "left")))
(setq org-latex-src-block-backend 'listings)
(setq ob-mermaid-cli-path "/etc/profiles/per-user/gabriela/bin/mmdc")
(after! org
  (require 'ob-mermaid)
  (add-to-list 'org-babel-load-languages '(mermaid . t))
  (defun my/org-babel-show-mermaid-result ()
    "Display a Mermaid diagram after explicitly rendering its source block."
    (when (equal (car (org-babel-get-src-block-info 'light)) "mermaid")
      (org-remove-inline-images)
      (org-display-inline-images)))
  (add-hook 'org-babel-after-execute-hook #'my/org-babel-show-mermaid-result))
(setq standard-indent 2)

(setq mouse-wheel-tilt-scroll t)
(require 'typst-ts-mode)
(add-to-list 'auto-mode-alist '("\\.typ\\'" . typst-ts-mode))
(setq typst-ts-preview-function 'find-file-other-window)

(setq org-modern-star "replace")

(after! writegood-mode
  (remove-hook 'text-mode-hook #'writegood-mode)
  ;; Passive voice is intentional; keep the other writing checks.
  (advice-add #'writegood-passive-voice-turn-on :override #'ignore)
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (bound-and-true-p writegood-mode)
        (writegood-passive-voice-turn-off)
        (font-lock-flush)))))
