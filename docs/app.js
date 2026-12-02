// =====================================================================
// ProgList PWA Core Application Engine
// Native Developer Productivity & Task Management (Apple HIG Standard)
// macOS NavigationSplitView & iOS NavigationStack Parity Engine
// =====================================================================

(function () {
  'use strict';

  // --- Constants & System Identifiers ---
  const STORAGE_KEYS = {
    TASKS: 'proglist_tasks_v1',
    FOLDERS: 'proglist_folders_v1',
    PROJECTS: 'proglist_projects_v1',
    CYCLES: 'proglist_cycles_v1',
    DELETED_TASKS: 'proglist_deleted_tasks_v1',
    DELETED_REPOS: 'proglist_deleted_repos_v1',
    DELETED_FOLDERS: 'proglist_deleted_folders_v1',
    DELETED_GITHUB_ISSUES: 'proglist_deleted_gh_issues_v1',
    SETTINGS: 'proglist_settings_v1',
    USER_PROFILE: 'proglist_user_profile_v1',
    GITHUB_ACCOUNTS: 'proglist_github_accounts_v1',
    KNOWN_ACCOUNTS: 'proglist_known_accounts_v1',
    ACTIVE_VIEW: 'proglist_active_view_v1',
    SIDEBAR_SELECTION: 'proglist_sidebar_selection_v1',
    TASK_VIEW_MODE: 'proglist_task_view_mode_v1',
    THEME: 'proglist_theme_preference'
  };

  const DEFAULT_FIREBASE_URL = 'https://your-project-default-rtdb.firebaseio.com';
  const DEFAULT_USER_EMAIL = '';

  // Exact binary-compatible UUIDs matching SwiftData models
  const LOCAL_FOLDER_ID = '00000000-0000-0000-0000-000000000001';
  const GITHUB_FOLDER_ID = '00000000-0000-0000-0000-000000000002';

  const PICKER_ICONS = {
    // Categories (matching Swift TaskCategory)
    feature: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z"/><path d="M5 3v4"/><path d="M19 17v4"/></svg>`,
    fix: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/></svg>`,
    bug: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="8" height="14" x="8" y="6" rx="4"/><path d="m19 7-3 2"/><path d="m5 7 3 2"/><path d="m19 19-3-2"/><path d="m5 19 3-2"/><path d="M20 13h-4"/><path d="M4 13h4"/><path d="m10 4 1 2"/><path d="m14 4-1 2"/></svg>`,
    note: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V8Z"/><path d="M15 3v5h5"/><path d="M8 13h8"/><path d="M8 17h5"/></svg>`,

    // Priorities (matching Swift TaskPriority)
    low: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"></line><polyline points="19 12 12 19 5 12"></polyline></svg>`,
    medium: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="5" y1="12" x2="19" y2="12"></line></svg>`,
    high: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="19" x2="12" y2="5"></line><polyline points="5 12 12 5 19 12"></polyline></svg>`,
    urgent: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z"></path><line x1="12" y1="9" x2="12" y2="13"></line><line x1="12" y1="17" x2="12.01" y2="17"></line></svg>`,

    // Statuses (matching Swift TaskStatus)
    pending: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"></circle><polyline points="12 6 12 12 16 14"></polyline></svg>`,
    inProgress: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"></circle><polygon points="10 8 16 12 10 16 10 8" fill="currentColor"></polygon></svg>`,
    completed: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"></circle><polyline points="9 12 12 15 16 10"></polyline></svg>`,
    cancelled: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"></circle><line x1="4.93" y1="4.93" x2="19.07" y2="19.07"></line></svg>`
  };

  const CATEGORY_MAP = {
    feature: { label: 'Feature', color: 'var(--apple-purple)', iconSvg: PICKER_ICONS.feature },
    fix: { label: 'Fix', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.fix },
    bug: { label: 'Bug', color: 'var(--apple-red)', iconSvg: PICKER_ICONS.bug },
    note: { label: 'Note', color: 'var(--apple-orange)', iconSvg: PICKER_ICONS.note },
    // Aliases & legacy compatibility
    Feature: { label: 'Feature', color: 'var(--apple-purple)', iconSvg: PICKER_ICONS.feature },
    Fix: { label: 'Fix', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.fix },
    Bug: { label: 'Bug', color: 'var(--apple-red)', iconSvg: PICKER_ICONS.bug },
    Note: { label: 'Note', color: 'var(--apple-orange)', iconSvg: PICKER_ICONS.note },
    refactor: { label: 'Refactor', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.fix },
    docs: { label: 'Docs', color: 'var(--apple-green)', iconSvg: PICKER_ICONS.note }
  };

  const PRIORITY_MAP = {
    low: { label: 'Low', color: 'var(--text-muted)', iconSvg: PICKER_ICONS.low },
    medium: { label: 'Medium', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.medium },
    high: { label: 'High', color: 'var(--apple-orange)', iconSvg: PICKER_ICONS.high },
    urgent: { label: 'Urgent', color: 'var(--apple-red)', iconSvg: PICKER_ICONS.urgent },
    // Aliases
    Low: { label: 'Low', color: 'var(--text-muted)', iconSvg: PICKER_ICONS.low },
    Medium: { label: 'Medium', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.medium },
    High: { label: 'High', color: 'var(--apple-orange)', iconSvg: PICKER_ICONS.high },
    Urgent: { label: 'Urgent', color: 'var(--apple-red)', iconSvg: PICKER_ICONS.urgent }
  };

  const STATUS_MAP = {
    pending: { label: 'Pending', pillClass: 'pending', color: 'var(--apple-orange)', iconSvg: PICKER_ICONS.pending },
    inProgress: { label: 'In Progress', pillClass: 'inProgress', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.inProgress },
    completed: { label: 'Completed', pillClass: 'completed', color: 'var(--apple-green)', iconSvg: PICKER_ICONS.completed },
    cancelled: { label: 'Cancelled', pillClass: 'cancelled', color: 'var(--text-muted)', iconSvg: PICKER_ICONS.cancelled },
    // Aliases
    Pending: { label: 'Pending', pillClass: 'pending', color: 'var(--apple-orange)', iconSvg: PICKER_ICONS.pending },
    InProgress: { label: 'In Progress', pillClass: 'inProgress', color: 'var(--accent-blue)', iconSvg: PICKER_ICONS.inProgress },
    Completed: { label: 'Completed', pillClass: 'completed', color: 'var(--apple-green)', iconSvg: PICKER_ICONS.completed },
    Cancelled: { label: 'Cancelled', pillClass: 'cancelled', color: 'var(--text-muted)', iconSvg: PICKER_ICONS.cancelled }
  };

  // --- Priority & Category Colors and Labels (Linear & Apple HIG Standards) ---
  const PRIORITY_COLORS = {
    low: 'var(--text-muted)',
    medium: 'var(--accent-blue)',
    high: 'var(--apple-orange)',
    urgent: 'var(--apple-red)',
    none: 'var(--text-muted)',
    Low: 'var(--text-muted)',
    Medium: 'var(--accent-blue)',
    High: 'var(--apple-orange)',
    Urgent: 'var(--apple-red)'
  };

  const PRIORITY_LABELS = {
    low: 'Low',
    medium: 'Medium',
    high: 'High',
    urgent: 'Urgent',
    none: 'None',
    Low: 'Low',
    Medium: 'Medium',
    High: 'High',
    Urgent: 'Urgent'
  };

  const CATEGORY_COLORS = {
    feature: 'var(--apple-purple)',
    fix: 'var(--accent-blue)',
    bug: 'var(--apple-red)',
    note: 'var(--apple-orange)',
    Feature: 'var(--apple-purple)',
    Fix: 'var(--accent-blue)',
    Bug: 'var(--apple-red)',
    Note: 'var(--apple-orange)',
    refactor: 'var(--accent-blue)',
    docs: 'var(--apple-green)'
  };

  const CATEGORY_LABELS = {
    feature: 'Feature',
    fix: 'Fix',
    bug: 'Bug',
    note: 'Note',
    Feature: 'Feature',
    Fix: 'Fix',
    Bug: 'Bug',
    Note: 'Note',
    refactor: 'Refactor',
    docs: 'Docs'
  };

  // --- Linear-Grade Priority & Status SVG Maps ---
  const LINEAR_PRIORITY_MAP = {
    urgent: {
      key: 'urgent',
      label: 'Urgent',
      color: '#f87171',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><rect x="2" y="2" width="12" height="12" rx="3" stroke="#f87171" stroke-width="1.6"/><path d="M8 5v3.5M8 11h.01" stroke="#f87171" stroke-width="1.8" stroke-linecap="round"/></svg>`
    },
    high: {
      key: 'high',
      label: 'High',
      color: '#fb923c',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><path d="M4 11.5v-2M8 11.5v-5M12 11.5v-8" stroke="#fb923c" stroke-width="1.8" stroke-linecap="round"/></svg>`
    },
    medium: {
      key: 'medium',
      label: 'Medium',
      color: '#fbbf24',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><path d="M5.5 11.5v-4M10.5 11.5v-6" stroke="#fbbf24" stroke-width="1.8" stroke-linecap="round"/></svg>`
    },
    low: {
      key: 'low',
      label: 'Low',
      color: '#94a3b8',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><path d="M8 11.5v-3" stroke="#94a3b8" stroke-width="1.8" stroke-linecap="round"/></svg>`
    },
    none: {
      key: 'none',
      label: 'No priority',
      color: 'var(--text-muted)',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><circle cx="4" cy="8" r="1.2" fill="currentColor" opacity="0.45"/><circle cx="8" cy="8" r="1.2" fill="currentColor" opacity="0.45"/><circle cx="12" cy="8" r="1.2" fill="currentColor" opacity="0.45"/></svg>`
    }
  };

  const LINEAR_STATUS_MAP = {
    pending: {
      key: 'pending',
      label: 'Pending',
      color: 'var(--text-muted)',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="5.5" stroke="currentColor" stroke-width="1.5" stroke-dasharray="2 2" opacity="0.6"/></svg>`
    },
    inProgress: {
      key: 'inProgress',
      label: 'In Progress',
      color: '#007AFF',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="5.5" stroke="#007AFF" stroke-width="1.5"/><path d="M8 2.5 A5.5 5.5 0 0 1 13.5 8 L8 8 Z" fill="#007AFF"/></svg>`
    },
    completed: {
      key: 'completed',
      label: 'Completed',
      color: '#30d158',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="6" fill="#30d158" opacity="0.18"/><circle cx="8" cy="8" r="5.5" stroke="#30d158" stroke-width="1.5"/><polyline points="5.5 8.2 7.2 9.8 10.8 6.2" stroke="#30d158" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`
    },
    cancelled: {
      key: 'cancelled',
      label: 'Cancelled',
      color: 'var(--text-muted)',
      svg: `<svg width="14" height="14" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="5.5" stroke="currentColor" stroke-width="1.5" opacity="0.45"/><line x1="4.5" y1="4.5" x2="11.5" y2="11.5" stroke="currentColor" stroke-width="1.5" opacity="0.6"/></svg>`
    }
  };

  function formatCompactDate(dateStr) {
    if (!dateStr) return '';
    const d = new Date(dateStr);
    if (isNaN(d.getTime())) return '';
    const now = new Date();
    const isToday = d.toDateString() === now.toDateString();
    if (isToday) return 'Today';
    const yesterday = new Date(now);
    yesterday.setDate(now.getDate() - 1);
    if (d.toDateString() === yesterday.toDateString()) return 'Yesterday';
    const month = d.toLocaleString('en-US', { month: 'short' });
    const day = d.getDate();
    return `${month} ${day}`;
  }

  // --- SLAs & Deadlines Detection Helpers ---
  function isTaskOverdue(task) {
    if (!task || !task.dueDate) return false;
    if (task.statusRaw === 'completed' || task.statusRaw === 'cancelled') return false;
    const dueTime = new Date(task.dueDate).getTime();
    if (isNaN(dueTime)) return false;
    return dueTime < Date.now();
  }

  function isTaskSlaUrgent(task) {
    if (!task || !task.dueDate) return false;
    if (task.statusRaw === 'completed' || task.statusRaw === 'cancelled') return false;
    if ((task.priorityRaw || '').toLowerCase() !== 'urgent') return false;
    const dueTime = new Date(task.dueDate).getTime();
    if (isNaN(dueTime)) return false;
    const diffMs = dueTime - Date.now();
    const hoursLeft = diffMs / (1000 * 60 * 60);
    return hoursLeft <= 24; // Within 24 hours of deadline or already overdue
  }

  // --- Linear-Grade Git Workflow & Auto-Close Engine ---
  const GREEK_TO_LATIN = {
    'α': 'a', 'ά': 'a', 'β': 'v', 'γ': 'g', 'δ': 'd', 'ε': 'e', 'έ': 'e',
    'ζ': 'z', 'η': 'i', 'ή': 'i', 'θ': 'th', 'ι': 'i', 'ί': 'i', 'ϊ': 'i', 'ΐ': 'i',
    'κ': 'k', 'λ': 'l', 'μ': 'm', 'ν': 'n', 'ξ': 'x', 'ο': 'o', 'ό': 'o',
    'π': 'p', 'ρ': 'r', 'σ': 's', 'ς': 's', 'τ': 't', 'υ': 'y', 'ύ': 'y', 'ϋ': 'y', 'ΰ': 'y',
    'φ': 'f', 'χ': 'ch', 'ψ': 'ps', 'ω': 'o', 'ώ': 'o'
  };

  function transliterateGreek(str) {
    if (!str) return '';
    return str.split('').map((char) => {
      const lower = char.toLowerCase();
      const latin = GREEK_TO_LATIN[lower];
      if (latin) {
        return char === lower ? latin : latin.toUpperCase();
      }
      return char;
    }).join('');
  }

  function slugifyForBranch(title, maxWords = 5) {
    if (!title) return 'task';
    const transliterated = transliterateGreek(title);
    return transliterated
      .toLowerCase()
      .normalize('NFD').replace(/[\u0300-\u036f]/g, '')
      .replace(/[^a-z0-9\s-_]/g, '')
      .trim()
      .replace(/[\s_]+/g, '-')
      .replace(/-+/g, '-')
      .split('-')
      .filter(Boolean)
      .slice(0, maxWords)
      .join('-') || 'task';
  }

  function getProjectPrefix(repoFullName) {
    if (!repoFullName) return 'PROG';
    let clean = repoFullName.trim();
    if (clean.includes('/')) {
      clean = clean.split('/')[1];
    }
    clean = clean.replace(/^local\//i, '').trim();

    // Canonical project overrides
    const lower = clean.toLowerCase();
    if (lower.includes('proglist')) return 'PROG';
    if (lower === 'personal' || lower === 'προσωπικο' || lower === 'προσωπικό') return 'PERS';
    if (lower.includes('rename')) return 'REN';
    if (lower.includes('tutorio')) return 'TUT';
    if (lower.startsWith('api') || lower.includes('-api') || lower.includes('_api')) return 'API';

    // Acronym from multiple words or camelCase
    const words = clean.replace(/[-_]+/g, ' ').replace(/([a-z])([A-Z])/g, '$1 $2').split(/\s+/).filter(Boolean);
    if (words.length >= 2) {
      const acronym = words.map((w) => w[0]).join('').toUpperCase().slice(0, 4);
      if (acronym.length >= 2) return acronym;
    }

    // Letters only prefix
    const lettersOnly = clean.replace(/[^a-zA-Z0-9]/g, '').toUpperCase();
    if (lettersOnly.length <= 4) return lettersOnly || 'TASK';
    return lettersOnly.slice(0, 4);
  }

  function getNextTaskIdentifier(repoFullName) {
    const prefix = getProjectPrefix(repoFullName);
    let maxNum = 100; // Linear standard starting at 101 or max existing + 1
    (state.tasks || []).forEach((t) => {
      if (!t) return;
      const tPrefix = getProjectPrefix(t.repoFullName);
      if (tPrefix === prefix) {
        if (t.identifier) {
          const m = t.identifier.match(/-(\d+)$/);
          if (m) {
            const val = parseInt(m[1], 10);
            if (!isNaN(val) && val > maxNum) maxNum = val;
          }
        }
        if (typeof t.gitHubIssueNumber === 'number' && t.gitHubIssueNumber > maxNum) {
          maxNum = t.gitHubIssueNumber;
        }
      }
    });
    return `${prefix}-${maxNum + 1}`;
  }

  function ensureTaskIdentifiers() {
    let changed = false;
    const prefixCounters = {};

    // Pass 1: compute existing max number per prefix
    (state.tasks || []).forEach((t) => {
      if (!t) return;
      const prefix = getProjectPrefix(t.repoFullName);
      if (!prefixCounters[prefix]) prefixCounters[prefix] = 100;

      if (t.identifier) {
        const m = t.identifier.match(/-(\d+)$/);
        if (m) {
          const val = parseInt(m[1], 10);
          if (!isNaN(val) && val > prefixCounters[prefix]) {
            prefixCounters[prefix] = val;
          }
        }
      } else if (typeof t.gitHubIssueNumber === 'number' && t.gitHubIssueNumber > 0) {
        if (t.gitHubIssueNumber > prefixCounters[prefix]) {
          prefixCounters[prefix] = t.gitHubIssueNumber;
        }
      }
    });

    // Pass 2: assign missing identifiers
    (state.tasks || []).forEach((t) => {
      if (!t) return;
      const prefix = getProjectPrefix(t.repoFullName);
      if (!t.identifier) {
        if (typeof t.gitHubIssueNumber === 'number' && t.gitHubIssueNumber > 0) {
          t.identifier = `${prefix}-${t.gitHubIssueNumber}`;
        } else {
          prefixCounters[prefix] = (prefixCounters[prefix] || 100) + 1;
          t.identifier = `${prefix}-${prefixCounters[prefix]}`;
        }
        changed = true;
      }
    });

    return changed;
  }

  function getTaskBranchName(task) {
    if (!task) return 'branch';
    const idStr = (task.identifier || (task.gitHubIssueNumber ? `issue-${task.gitHubIssueNumber}` : `task-${task.id.slice(0, 4)}`)).toLowerCase();
    const slug = slugifyForBranch(task.title);
    return `${idStr}-${slug}`;
  }

  function getGitBranchCommand(task) {
    return `git checkout -b ${getTaskBranchName(task)}`;
  }

  function fallbackCopyText(text) {
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.style.position = 'fixed';
    ta.style.left = '-9999px';
    ta.style.top = '-9999px';
    document.body.appendChild(ta);
    ta.select();
    try {
      document.execCommand('copy');
    } catch (e) {
      console.warn('Fallback copy error:', e);
    }
    document.body.removeChild(ta);
  }

  function copyGitBranch(task, triggerBtn = null) {
    if (!task) return;
    const cmd = getGitBranchCommand(task);

    const onCopied = () => {
      hapticFeedback();
      showToast(`Copied: ${cmd}`);
      if (triggerBtn) {
        triggerBtn.classList.add('copied');
        const labelEl = triggerBtn.querySelector('.branch-btn-label');
        const origText = labelEl ? labelEl.textContent : null;
        if (labelEl) labelEl.textContent = 'Copied!';
        setTimeout(() => {
          triggerBtn.classList.remove('copied');
          if (labelEl && origText) labelEl.textContent = origText;
        }, 1800);
      }
    };

    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(cmd).then(onCopied).catch(() => {
        fallbackCopyText(cmd);
        onCopied();
      });
    } else {
      fallbackCopyText(cmd);
      onCopied();
    }
  }

  function escapeRegExp(str) {
    if (!str) return '';
    return String(str).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  }

  function processGitHubAutoCloseEvidence(evidenceList, showNotification = true) {
    if (!Array.isArray(evidenceList) || evidenceList.length === 0) return [];
    const closedTasks = [];

    evidenceList.forEach((ev) => {
      const rawText = `${ev.text || ''} ${ev.message || ''} ${ev.title || ''} ${ev.body || ''} ${ev.headRef || ''}`;
      const textLower = rawText.toLowerCase();

      state.tasks.forEach((task) => {
        if (task.statusRaw === 'completed') return;

        const issueNum = task.gitHubIssueNumber ? String(task.gitHubIssueNumber) : null;
        const identifier = (task.identifier || '').toLowerCase();
        const branchName = getTaskBranchName(task).toLowerCase();
        let matched = false;
        let matchReason = '';

        // 1. Closing keywords (Closes #101, Fixes #101, Resolves #101, Closes PROG-101)
        if (issueNum) {
          const safeIssueNum = escapeRegExp(issueNum);
          const closeRegex = new RegExp(`\\b(?:close|closes|closed|closing|fix|fixes|fixed|fixing|resolve|resolves|resolved|resolving)\\s+(?:#|prog-)?${safeIssueNum}\\b`, 'i');
          if (closeRegex.test(textLower)) {
            matched = true;
            matchReason = `Closes #${issueNum}`;
          }
        }
        if (!matched && identifier) {
          const safeIdentifier = escapeRegExp(identifier);
          const idRegex = new RegExp(`\\b(?:close|closes|closed|closing|fix|fixes|fixed|fixing|resolve|resolves|resolved|resolving)\\s+${safeIdentifier}\\b`, 'i');
          if (idRegex.test(textLower)) {
            matched = true;
            matchReason = `Closes ${task.identifier}`;
          }
        }

        // 2. Direct branch name mention (prog-101-fix-auth-flow or prog-101)
        if (!matched && branchName && textLower.includes(branchName)) {
          matched = true;
          matchReason = `Branch ${branchName}`;
        }
        if (!matched && identifier && textLower.includes(identifier)) {
          matched = true;
          matchReason = `Branch ID ${task.identifier}`;
        }

        // 3. PR head branch matching
        if (!matched && ev.headRef) {
          const hr = ev.headRef.toLowerCase();
          if (hr === branchName || hr.startsWith(identifier + '-') || hr === identifier) {
            if (ev.merged || ev.state === 'closed') {
              matched = true;
              matchReason = `PR Branch ${ev.headRef}`;
            }
          }
        }

        if (matched) {
          task.statusRaw = 'completed';
          task.gitHubAutoClosed = true;
          task.updatedAt = new Date().toISOString();
          task.autoClosedEvidence = {
            type: ev.type || 'commit',
            ref: ev.ref || ev.sha || (ev.number ? `#${ev.number}` : 'HEAD'),
            reason: matchReason,
            timestamp: new Date().toISOString()
          };
          closedTasks.push(task);
        }
      });
    });

    if (closedTasks.length > 0) {
      saveLocalState();
      renderApp();
      triggerAutoSync(); // Realtime Firebase RTDB sync!
      if (showNotification) {
        const summary = closedTasks.map((t) => t.identifier || '#' + t.gitHubIssueNumber).join(', ');
        showToast(`🎉 GitHub Auto-Close: Completed ${summary}`);
      }
    }

    return closedTasks;
  }

  async function scanGitHubForAutoClose(options = { showNotification: false, force: false }) {
    const icon = document.getElementById('icon-scan-gh-autoclose');
    if (icon) icon.classList.add('spinning');

    try {
      if (!hasConnectedGitHubAccount()) {
        if (options && options.showNotification) showToast('Connect a GitHub account first to scan repositories.');
        return [];
      }
      const reposToScan = new Set();
      state.projects.forEach((p) => {
        if (!p.isLocal && p.isLinked && p.fullName) {
          reposToScan.add(p.fullName);
        }
      });
      state.tasks.forEach((t) => {
        if (t.statusRaw !== 'completed' && t.repoFullName && !t.repoFullName.startsWith('local/')) {
          reposToScan.add(t.repoFullName);
        }
      });
      if (reposToScan.size === 0) {
        if (options && options.showNotification) showToast('No linked GitHub repositories to scan.');
        return [];
      }

      const evidenceList = [];
      const activeGh = (state.gitHubAccounts || []).find((a) => a.isActive) || (state.gitHubAccounts && state.gitHubAccounts[0]);
      const headers = { 'Accept': 'application/vnd.github+json' };
      if (activeGh && activeGh.token) {
        headers['Authorization'] = `Bearer ${activeGh.token}`;
      }

      for (const repoFullName of reposToScan) {
        try {
          const commitsRes = await fetch(`https://api.github.com/repos/${repoFullName}/commits?per_page=30`, { headers });
          if (commitsRes.ok) {
            const commits = await commitsRes.json();
            if (Array.isArray(commits)) {
              commits.forEach((c) => {
                evidenceList.push({
                  type: 'commit',
                  repo: repoFullName,
                  sha: (c.sha || '').slice(0, 7),
                  ref: (c.sha || '').slice(0, 7),
                  message: c.commit ? c.commit.message : '',
                  author: c.commit && c.commit.author ? c.commit.author.name : '',
                  url: c.html_url || ''
                });
              });
            }
          }

          const pullsRes = await fetch(`https://api.github.com/repos/${repoFullName}/pulls?state=all&per_page=30`, { headers });
          if (pullsRes.ok) {
            const pulls = await pullsRes.json();
            if (Array.isArray(pulls)) {
              pulls.forEach((pr) => {
                evidenceList.push({
                  type: 'pr',
                  repo: repoFullName,
                  number: pr.number,
                  ref: `#${pr.number}`,
                  title: pr.title || '',
                  body: pr.body || '',
                  headRef: pr.head ? pr.head.ref : '',
                  state: pr.state,
                  merged: !!pr.merged_at,
                  url: pr.html_url || ''
                });
              });
            }
          }
        } catch (repoErr) {
          console.warn(`[GitHub Auto-Close] Repo scan skipped for ${repoFullName}:`, repoErr);
        }
      }

      const closed = processGitHubAutoCloseEvidence(evidenceList, options.showNotification);
      if (options.showNotification && closed.length === 0) {
        showToast('GitHub scan complete: No pending tasks matched.');
      }
      return closed;
    } catch (err) {
      console.warn('[GitHub Auto-Close] Global scan error:', err);
      if (options.showNotification) {
        showToast('GitHub scan completed (offline or private repo)');
      }
      return [];
    } finally {
      if (icon) icon.classList.remove('spinning');
    }
  }

  // =====================================================================
  // GITHUB ISSUES BIDIRECTIONAL SYNC & INDICATORS ENGINE (Swift Parity)
  // =====================================================================

  const GITHUB_ISSUE_ICONS = {
    open: `<svg width="11" height="11" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/><path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/></svg>`,
    closed: `<svg width="11" height="11" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M11.28 6.78a.75.75 0 0 0-1.06-1.06L7.25 8.69 5.78 7.22a.75.75 0 0 0-1.06 1.06l2 2a.75.75 0 0 0 1.06 0l3.5-3.5Z"/><path d="M16 8A8 8 0 1 1 0 8a8 8 0 0 1 16 0Zm-1.5 0a6.5 6.5 0 1 0-13 0 6.5 6.5 0 0 0 13 0Z"/></svg>`,
    not_planned: `<svg width="11" height="11" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Zm9.78-2.22-5.5 5.5a.749.749 0 0 1-1.275-.326.749.749 0 0 1 .215-.734l5.5-5.5a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042Z"/></svg>`,
    comments: `<svg width="11" height="11" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/></svg>`
  };

  function getGitHubTokenForRepo(repoFullName) {
    const accounts = state.gitHubAccounts || [];
    if (accounts.length === 0) return '';
    if (repoFullName && repoFullName.includes('/')) {
      const owner = repoFullName.split('/')[0].trim().toLowerCase();
      const matched = accounts.find((a) => (a.username || a.id || '').trim().toLowerCase() === owner && a.token);
      if (matched) return matched.token;
    }
    const active = accounts.find((a) => a.isActive && a.token) || accounts.find((a) => a.token);
    return active ? active.token : '';
  }

  function buildGitHubHeaders(repoFullName, hasJsonBody = false) {
    const headers = {
      'Accept': 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28'
    };
    const token = getGitHubTokenForRepo(repoFullName);
    if (token && !token.startsWith('web_session_')) {
      headers['Authorization'] = `Bearer ${token}`;
    }
    if (hasJsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    return headers;
  }

  function isTaskLinkedToGitHubIssue(task) {
    if (!task) return false;
    const num = parseInt(task.gitHubIssueNumber, 10);
    if (!num || isNaN(num) || num <= 0) return false;
    const isRemoteRepo = !!(task.repoFullName && !task.repoFullName.startsWith('local/'));
    return !!(task.gitHubIssueEnabled || task.gitHubIssueState || task.gitHubHTMLURL || isRemoteRepo);
  }

  function getGitHubIssueStatusMeta(task) {
    const rawState = (task?.gitHubIssueState || '').toLowerCase();
    const rawReason = (task?.gitHubIssueStateReason || '').toLowerCase();
    const taskStatus = task?.statusRaw || 'pending';

    const isNotPlanned = rawReason === 'not_planned' || (rawState === 'closed' && taskStatus === 'cancelled') || (!rawState && taskStatus === 'cancelled');
    const isClosed = rawState === 'closed' || isNotPlanned || (!rawState && taskStatus === 'completed');

    if (isNotPlanned) {
      return { key: 'not_planned', cls: 'is-not-planned', label: 'Not Planned', iconSvg: GITHUB_ISSUE_ICONS.not_planned };
    }
    if (isClosed) {
      return { key: 'closed', cls: 'is-closed', label: 'Closed', iconSvg: GITHUB_ISSUE_ICONS.closed };
    }
    return { key: 'open', cls: 'is-open', label: 'Open', iconSvg: GITHUB_ISSUE_ICONS.open };
  }

  function getSafeGitHubLabelColors(hexColor) {
    const clean = String(hexColor || '').replace(/[^0-9a-fA-F]/g, '').slice(0, 6);
    if (clean.length !== 6) {
      return { bg: 'rgba(130, 140, 160, 0.16)', border: 'rgba(130, 140, 160, 0.3)', text: 'var(--text-primary)', dot: '#8e8e93' };
    }
    const r = parseInt(clean.slice(0, 2), 16);
    const g = parseInt(clean.slice(2, 4), 16);
    const b = parseInt(clean.slice(4, 6), 16);
    const isLightTheme = document.body.classList.contains('light-theme');
    const lr = isLightTheme ? Math.round(r * 0.65) : Math.min(255, Math.round(r + (255 - r) * 0.35));
    const lg = isLightTheme ? Math.round(g * 0.65) : Math.min(255, Math.round(g + (255 - g) * 0.35));
    const lb = isLightTheme ? Math.round(b * 0.65) : Math.min(255, Math.round(b + (255 - b) * 0.35));
    return {
      bg: `rgba(${r}, ${g}, ${b}, ${isLightTheme ? '0.13' : '0.16'})`,
      border: `rgba(${r}, ${g}, ${b}, 0.36)`,
      text: `rgb(${lr}, ${lg}, ${lb})`,
      dot: `#${clean}`
    };
  }

  function sanitizeGitHubUrl(url, fallbackRepo, fallbackIssueNum) {
    if (typeof url === 'string' && /^https:\/\/github\.com\/[^\s]+$/i.test(url.trim())) {
      return url.trim();
    }
    if (fallbackRepo && !fallbackRepo.startsWith('local/') && fallbackIssueNum) {
      return `https://github.com/${fallbackRepo}/issues/${fallbackIssueNum}`;
    }
    return '';
  }

  function renderGitHubIssueBadgeHtml(task) {
    if (!isTaskLinkedToGitHubIssue(task)) return '';
    const num = parseInt(task.gitHubIssueNumber, 10);
    const meta = getGitHubIssueStatusMeta(task);
    const href = sanitizeGitHubUrl(task.gitHubHTMLURL, task.repoFullName, num);
    const title = `GitHub Issue #${num} • ${meta.label}${href ? ' (Click to open on GitHub)' : ''}`;

    if (href) {
      return `<a href="${escapeHtml(href)}" target="_blank" rel="noopener noreferrer" class="gh-issue-state-pill ${meta.cls}" data-stop-row-click="true" title="${escapeHtml(title)}">${meta.iconSvg}<span>#${num}</span></a>`;
    }
    return `<span class="gh-issue-state-pill ${meta.cls}" title="${escapeHtml(title)}">${meta.iconSvg}<span>#${num}</span></span>`;
  }

  function renderGitHubLabelsHtml(task, maxCount = 2) {
    const labels = Array.isArray(task?.gitHubLabels) ? task.gitHubLabels : [];
    if (labels.length === 0) return '';
    const shown = maxCount > 0 ? labels.slice(0, maxCount) : labels;
    const extraCount = maxCount > 0 ? Math.max(0, labels.length - maxCount) : 0;
    const pills = shown
      .map((l) => {
        const c = getSafeGitHubLabelColors(l.color);
        return `<span class="gh-label-pill" style="background: ${c.bg}; border-color: ${c.border}; color: ${c.text};" title="${escapeHtml(l.description || l.name)}"><span class="gh-label-dot" style="background: ${c.dot};"></span><span>${escapeHtml(l.name)}</span></span>`;
      })
      .join('');
    const extraBadge = extraCount > 0
      ? `<span class="gh-label-pill" style="background: rgba(255,255,255,0.06); color: var(--text-muted);" title="${extraCount} more labels">+${extraCount}</span>`
      : '';
    return pills + extraBadge;
  }

  function markGitHubIssueDeleted(repoFullName, issueNumber) {
    if (!repoFullName || !issueNumber) return;
    if (!state.deletedGitHubIssues || typeof state.deletedGitHubIssues !== 'object') {
      state.deletedGitHubIssues = {};
    }
    const key = repoFullName.trim();
    const arr = Array.isArray(state.deletedGitHubIssues[key]) ? state.deletedGitHubIssues[key] : [];
    if (!arr.includes(issueNumber)) {
      arr.push(issueNumber);
      state.deletedGitHubIssues[key] = arr;
    }
  }

  function unmarkGitHubIssueDeleted(repoFullName, issueNumber) {
    if (!repoFullName || !issueNumber || !state.deletedGitHubIssues) return;
    Object.keys(state.deletedGitHubIssues).forEach((k) => {
      if (k.toLowerCase() === repoFullName.toLowerCase() && Array.isArray(state.deletedGitHubIssues[k])) {
        state.deletedGitHubIssues[k] = state.deletedGitHubIssues[k].filter((n) => n !== issueNumber);
        if (state.deletedGitHubIssues[k].length === 0) {
          delete state.deletedGitHubIssues[k];
        }
      }
    });
  }

  function inferCategoryFromGitHubIssue(rawTitle, labels) {
    let cleanTitle = (rawTitle || '').trim();
    let category = null;

    if (cleanTitle.startsWith('[')) {
      const closeIdx = cleanTitle.indexOf(']');
      if (closeIdx > 1) {
        const tag = cleanTitle.slice(1, closeIdx).trim().toLowerCase();
        if (['feature', 'enhancement'].includes(tag)) category = 'feature';
        else if (['bug', 'defect'].includes(tag)) category = 'bug';
        else if (['fix', 'hotfix', 'patch'].includes(tag)) category = 'fix';
        else if (['note', 'docs', 'documentation'].includes(tag)) category = 'note';
        if (category) {
          cleanTitle = cleanTitle.slice(closeIdx + 1).trim();
        }
      }
    }

    if (!category && Array.isArray(labels)) {
      const names = labels.map((l) => (l.name || '').toLowerCase());
      if (names.some((n) => n.includes('bug'))) category = 'bug';
      else if (names.some((n) => n.includes('fix') || n.includes('hotfix'))) category = 'fix';
      else if (names.some((n) => n.includes('doc') || n.includes('note'))) category = 'note';
    }

    return {
      cleanTitle: cleanTitle || rawTitle || 'Untitled Issue',
      categoryRaw: category || 'feature'
    };
  }

  async function fetchGitHubIssues(repoFullName, stateParam = 'all') {
    if (!repoFullName || repoFullName.startsWith('local/')) {
      return { ok: false, status: 400, message: 'Invalid repository name' };
    }
    const allIssues = [];
    const maxPages = 5;
    let page = 1;
    const hasToken = !!getGitHubTokenForRepo(repoFullName);

    while (page <= maxPages) {
      const url = `https://api.github.com/repos/${repoFullName}/issues?state=${encodeURIComponent(stateParam)}&per_page=100&page=${page}&sort=created&direction=desc&_t=${Date.now()}`;
      try {
        const res = await fetch(url, {
          method: 'GET',
          headers: buildGitHubHeaders(repoFullName, false),
          cache: 'no-store'
        });
        if (!res.ok) {
          let apiMsg = '';
          try {
            const errBody = await res.json();
            apiMsg = errBody?.message || '';
          } catch (e) {}
          if (page === 1) {
            let friendly = apiMsg || `GitHub HTTP ${res.status}`;
            if (res.status === 401) {
              friendly = 'GitHub OAuth token expired or invalid. Reconnect GitHub in Settings.';
            } else if (res.status === 404 && !hasToken) {
              friendly = 'Private repository or missing OAuth token. Reconnect GitHub in Settings.';
            } else if (res.status === 403 && !hasToken) {
              friendly = 'GitHub API rate limit reached without OAuth token. Reconnect GitHub in Settings.';
            }
            return { ok: false, status: res.status, message: friendly };
          }
          break;
        }
        const array = await res.json();
        if (!Array.isArray(array) || array.length === 0) break;

        // Exclude Pull Requests (GitHub Issues REST endpoint includes PRs)
        const pureIssues = array.filter((item) => item && !item.pull_request);
        allIssues.push(...pureIssues);

        if (array.length < 100) break;
        page += 1;
      } catch (err) {
        console.warn(`[GitHubIssueSync] Error fetching issues page ${page} for ${repoFullName}:`, err);
        if (page === 1) {
          return { ok: false, status: 0, message: 'Network error reaching GitHub API.' };
        }
        break;
      }
    }

    return { ok: true, issues: allIssues };
  }

  const activeIssueSyncRepos = new Map();
  const lastRepoIssueSyncAt = new Map();
  const repoIssueSyncStatus = new Map();

  async function syncGitHubIssuesForRepo(repoFullName, options = { showToast: false, force: false }) {
    if (!repoFullName || repoFullName.startsWith('local/') || !hasConnectedGitHubAccount()) return 0;
    const normRepo = repoFullName.toLowerCase();
    const project = (state.projects || []).find((p) => !p.isLocal && p.isLinked && (p.fullName || '').toLowerCase() === normRepo);
    if (!project) return 0;

    if (activeIssueSyncRepos.has(normRepo)) {
      const inflightCount = await activeIssueSyncRepos.get(normRepo);
      if (options.showToast && typeof inflightCount === 'number' && inflightCount >= 0) {
        const st = repoIssueSyncStatus.get(normRepo);
        if (st && st.state === 'ok') {
          showToast(`${project.name}: Synced ${inflightCount} issues (${st.openCount} open, ${st.closedCount} closed).`);
        }
      }
      return inflightCount;
    }
    const lastSync = lastRepoIssueSyncAt.get(normRepo) || 0;
    if (!options.force && Date.now() - lastSync < 12000) return 0;

    const runSync = (async () => {
      repoIssueSyncStatus.set(normRepo, {
        ...(repoIssueSyncStatus.get(normRepo) || {}),
        state: 'syncing',
        errorMessage: ''
      });
      const spinBtn = document.getElementById('icon-sync-repo-issues');
      if (spinBtn) spinBtn.classList.add('spinning');
      const syncBtnLabel = document.getElementById('btn-sync-repo-issues-label');
      if (syncBtnLabel) syncBtnLabel.textContent = 'Syncing...';

    try {
      const fetchResult = await fetchGitHubIssues(project.fullName, 'all');
      if (!fetchResult || !fetchResult.ok || !Array.isArray(fetchResult.issues)) {
        const errMsg = fetchResult?.message || `Could not fetch issues for ${project.fullName}.`;
        repoIssueSyncStatus.set(normRepo, {
          state: 'error',
          statusCode: fetchResult?.status || 0,
          errorMessage: errMsg,
          at: Date.now()
        });
        if (options.showToast || fetchResult?.status === 401 || fetchResult?.status === 403 || fetchResult?.status === 404) {
          showToast(`${project.name}: ${errMsg}`);
        }
        const curSel = state.sidebarSelection;
        if (curSel && ((curSel.type === 'project' && (curSel.repoFullName || '').toLowerCase() === normRepo) || (curSel.type === 'folder' && curSel.folderId === GITHUB_FOLDER_ID))) {
          renderDetailPane();
        }
        return -1;
      }
      const allIssues = fetchResult.issues;

      lastRepoIssueSyncAt.set(normRepo, Date.now());
      const canonicalRepo = project.fullName;
      const localTasks = (state.tasks || []).filter((t) => (t.repoFullName || '').toLowerCase() === normRepo);

      // Normalize casing on local tasks
      let hasChanges = false;
      localTasks.forEach((t) => {
        if (t.repoFullName !== canonicalRepo) {
          t.repoFullName = canonicalRepo;
          hasChanges = true;
        }
      });

      const tasksByIssueNum = new Map();
      localTasks.forEach((t) => {
        if (t.gitHubIssueNumber) {
          tasksByIssueNum.set(Number(t.gitHubIssueNumber), t);
        }
      });

      // Deduplicate incoming issues by number
      const seenNums = new Set();
      const dedupedIssues = [];
      allIssues.forEach((issue) => {
        if (issue && issue.number && !seenNums.has(issue.number)) {
          seenNums.add(issue.number);
          dedupedIssues.push(issue);
        }
      });

      let openCount = 0;
      let closedCount = 0;
      let importedCount = 0;
      let updatedCount = 0;

      for (const issue of dedupedIssues) {
        unmarkGitHubIssueDeleted(canonicalRepo, issue.number);

        const isClosed = (issue.state || '').toLowerCase() === 'closed';
        const stateReason = issue.state_reason || null;
        const isNotPlanned = (stateReason || '').toLowerCase() === 'not_planned';
        const targetStatus = isClosed ? (isNotPlanned ? 'cancelled' : 'completed') : 'pending';

        if (isClosed) closedCount += 1;
        else openCount += 1;

        const mappedLabels = Array.isArray(issue.labels)
          ? issue.labels.map((l) => ({
              name: l.name || '',
              color: l.color || '8e8e93',
              description: l.description || ''
            })).filter((l) => l.name)
          : [];

        const issueCreatedAt = issue.created_at || new Date().toISOString();
        const issueUpdatedAt = issue.updated_at || new Date().toISOString();
        const existingTask = tasksByIssueNum.get(issue.number);

        if (existingTask) {
          if (!existingTask.gitHubIssueEnabled) {
            existingTask.gitHubIssueEnabled = true;
            hasChanges = true;
          }

          if (isClosed) {
            if (existingTask.statusRaw !== targetStatus) {
              existingTask.statusRaw = targetStatus;
              existingTask.gitHubIssueState = issue.state;
              existingTask.gitHubIssueStateReason = stateReason;
              existingTask.updatedAt = issueUpdatedAt;
              updatedCount += 1;
              hasChanges = true;
            }
          } else {
            const localIsClosed = (existingTask.statusRaw === 'completed' || existingTask.statusRaw === 'cancelled');
            if (localIsClosed) {
              if (stateReason === 'reopened' && new Date(issueUpdatedAt).getTime() > new Date(existingTask.updatedAt || 0).getTime()) {
                existingTask.statusRaw = 'pending';
                existingTask.gitHubIssueState = 'open';
                existingTask.gitHubIssueStateReason = 'reopened';
                existingTask.updatedAt = issueUpdatedAt;
                updatedCount += 1;
                hasChanges = true;
              } else if (getGitHubTokenForRepo(canonicalRepo)) {
                pushTaskStatusToGitHub(existingTask);
              }
            } else {
              if (existingTask.gitHubIssueState !== issue.state || existingTask.gitHubIssueStateReason !== stateReason) {
                existingTask.gitHubIssueState = issue.state;
                existingTask.gitHubIssueStateReason = stateReason;
                hasChanges = true;
              }
            }
          }

          if (!existingTask.taskDetails && issue.body) {
            existingTask.taskDetails = issue.body;
            hasChanges = true;
          }
          const newLabelsJson = JSON.stringify(mappedLabels);
          if (JSON.stringify(existingTask.gitHubLabels || []) !== newLabelsJson) {
            existingTask.gitHubLabels = mappedLabels;
            hasChanges = true;
          }
          if (existingTask.gitHubIssueState !== issue.state) {
            existingTask.gitHubIssueState = issue.state;
            hasChanges = true;
          }
          if (existingTask.gitHubIssueStateReason !== stateReason) {
            existingTask.gitHubIssueStateReason = stateReason;
            hasChanges = true;
          }
          if (existingTask.gitHubAuthor !== (issue.user?.login || null)) {
            existingTask.gitHubAuthor = issue.user?.login || null;
            hasChanges = true;
          }
          if (existingTask.gitHubAuthorAvatarURL !== (issue.user?.avatar_url || null)) {
            existingTask.gitHubAuthorAvatarURL = issue.user?.avatar_url || null;
            hasChanges = true;
          }
          if ((existingTask.gitHubCommentsCount || 0) !== (issue.comments || 0)) {
            existingTask.gitHubCommentsCount = issue.comments || 0;
            hasChanges = true;
          }
          if (existingTask.gitHubClosedAt !== (issue.closed_at || null)) {
            existingTask.gitHubClosedAt = issue.closed_at || null;
            hasChanges = true;
          }
          if (existingTask.gitHubHTMLURL !== (issue.html_url || null)) {
            existingTask.gitHubHTMLURL = issue.html_url || null;
            hasChanges = true;
          }
          if (!existingTask.assignee && issue.assignee?.login) {
            existingTask.assignee = issue.assignee.login;
            hasChanges = true;
          }
        } else {
          const parsed = inferCategoryFromGitHubIssue(issue.title, mappedLabels);
          const normClean = parsed.cleanTitle.toLowerCase();
          const normRaw = (issue.title || '').trim().toLowerCase();

          const matchingUnlinked = localTasks.find((t) => {
            if (t.gitHubIssueNumber) return false;
            const lt = (t.title || '').trim().toLowerCase();
            const ltClean = lt.replace(/^\[[^\]]+\]\s*/, '');
            return lt === normClean || lt === normRaw || ltClean === normClean;
          });

          if (matchingUnlinked) {
            matchingUnlinked.gitHubIssueNumber = issue.number;
            matchingUnlinked.gitHubIssueEnabled = true;
            matchingUnlinked.gitHubIssueState = issue.state;
            matchingUnlinked.gitHubIssueStateReason = stateReason;
            matchingUnlinked.gitHubAuthor = issue.user?.login || null;
            matchingUnlinked.gitHubAuthorAvatarURL = issue.user?.avatar_url || null;
            matchingUnlinked.gitHubCommentsCount = issue.comments || 0;
            matchingUnlinked.gitHubClosedAt = issue.closed_at || null;
            matchingUnlinked.gitHubHTMLURL = issue.html_url || null;
            matchingUnlinked.gitHubLabels = mappedLabels;
            if (isClosed && matchingUnlinked.statusRaw !== 'completed' && matchingUnlinked.statusRaw !== 'cancelled') {
              matchingUnlinked.statusRaw = targetStatus;
            }
            matchingUnlinked.updatedAt = new Date().toISOString();
            tasksByIssueNum.set(issue.number, matchingUnlinked);
            updatedCount += 1;
            hasChanges = true;
          } else {
            const currentCycle = getCurrentCycle();
            const prefix = getProjectPrefix(canonicalRepo);
            const newTask = {
              id: safeUUID(),
              title: parsed.cleanTitle,
              taskDetails: issue.body || '',
              categoryRaw: parsed.categoryRaw,
              priorityRaw: 'medium',
              statusRaw: targetStatus,
              repoFullName: canonicalRepo,
              identifier: `${prefix}-${issue.number}`,
              cycleId: (!isClosed && currentCycle) ? currentCycle.id : null,
              gitHubIssueNumber: issue.number,
              gitHubIssueEnabled: true,
              gitHubIssueState: issue.state,
              gitHubIssueStateReason: stateReason,
              gitHubAuthor: issue.user?.login || null,
              gitHubAuthorAvatarURL: issue.user?.avatar_url || null,
              gitHubCommentsCount: issue.comments || 0,
              gitHubClosedAt: issue.closed_at || null,
              gitHubHTMLURL: issue.html_url || null,
              gitHubLabels: mappedLabels,
              assignee: issue.assignee?.login || issue.user?.login || null,
              createdAt: issueCreatedAt,
              updatedAt: issueUpdatedAt,
              llmExportable: true
            };
            state.tasks.unshift(newTask);
            tasksByIssueNum.set(issue.number, newTask);
            importedCount += 1;
            hasChanges = true;
          }
        }
      }

      // Push local tasks in this repo that have gitHubIssueEnabled without an issue number yet
      if (getGitHubTokenForRepo(canonicalRepo)) {
        const unpushedTasks = (state.tasks || []).filter(
          (t) => (t.repoFullName || '').toLowerCase() === normRepo && t.gitHubIssueEnabled && !t.gitHubIssueNumber
        );
        for (const t of unpushedTasks) {
          const normTitle = (t.title || '').trim().toLowerCase();
          const normCleanTitle = normTitle.replace(/^\[[^\]]+\]\s*/, '');
          const matchedRemote = dedupedIssues.find((iss) => {
            const rt = (iss.title || '').trim().toLowerCase();
            const rc = rt.replace(/^\[[^\]]+\]\s*/, '');
            return rt === normTitle || rc === normCleanTitle || rt === `[${(t.categoryRaw || 'feature').toLowerCase()}] ${normCleanTitle}`;
          });
          if (matchedRemote) {
            t.gitHubIssueNumber = matchedRemote.number;
            t.gitHubIssueState = matchedRemote.state;
            t.gitHubIssueStateReason = matchedRemote.state_reason || null;
            t.gitHubHTMLURL = matchedRemote.html_url || null;
            hasChanges = true;
          } else {
            await createGitHubIssueForTask(t);
          }
        }
      }

      // Update repository open/closed pure issue counts
      if (
        project.openIssuesCount !== openCount ||
        project.closedIssuesCount !== closedCount ||
        !project.issuesSyncedOnce
      ) {
        project.openIssuesCount = openCount;
        project.closedIssuesCount = closedCount;
        project.issuesSyncedOnce = true;
        hasChanges = true;
      }

      const disc = (state.gitHubDiscoveredRepos || []).find((r) => (r.fullName || '').toLowerCase() === normRepo);
      if (disc && (disc.openIssuesCount !== openCount || disc.closedIssuesCount !== closedCount)) {
        disc.openIssuesCount = openCount;
        disc.closedIssuesCount = closedCount;
        hasChanges = true;
      }

      if (ensureTaskIdentifiers()) {
        hasChanges = true;
      }

      const syncedIso = new Date().toISOString();
      project.lastIssueSyncAt = syncedIso;
      repoIssueSyncStatus.set(normRepo, {
        state: 'ok',
        statusCode: 200,
        errorMessage: '',
        syncedAt: syncedIso,
        count: dedupedIssues.length,
        openCount,
        closedCount
      });

      if (hasChanges) {
        saveLocalState();
        renderApp();
        triggerAutoSync(600);
      } else {
        const curSel = state.sidebarSelection;
        if (curSel && ((curSel.type === 'project' && (curSel.repoFullName || '').toLowerCase() === normRepo) || (curSel.type === 'folder' && curSel.folderId === GITHUB_FOLDER_ID))) {
          renderDetailPane();
        }
      }

      // Asynchronously sync real GitHub milestones & releases for this repo
      syncGitHubMilestonesAndReleases(canonicalRepo, options.force).catch(() => {});

      if (options.showToast) {
        if (dedupedIssues.length === 0) {
          showToast(`${project.name}: 0 GitHub issues found.`);
        } else {
          showToast(`${project.name}: Synced ${dedupedIssues.length} issues (${openCount} open, ${closedCount} closed).`);
        }
      }
      return dedupedIssues.length;
    } finally {
      activeIssueSyncRepos.delete(normRepo);
      const latestSpinBtn = document.getElementById('icon-sync-repo-issues');
      if (latestSpinBtn) latestSpinBtn.classList.remove('spinning');
      const latestLabel = document.getElementById('btn-sync-repo-issues-label');
      if (latestLabel) latestLabel.textContent = 'Sync Issues';
    }
    })();
    activeIssueSyncRepos.set(normRepo, runSync);
    return await runSync;
  }

  // --- Real GitHub Milestones & Releases Ingestion Engine ---
  const repoMilestonesSyncAt = new Map();

  async function syncGitHubMilestonesAndReleases(repoFullName, force = false) {
    if (!repoFullName || repoFullName.startsWith('local/') || !hasConnectedGitHubAccount()) return [];
    const norm = repoFullName.toLowerCase();
    const lastSync = repoMilestonesSyncAt.get(norm) || 0;
    if (!force && Date.now() - lastSync < 300000) return []; // 5 min debounce
    repoMilestonesSyncAt.set(norm, Date.now());

    const proj = (state.projects || []).find((p) => !p.isLocal && (p.fullName || '').toLowerCase() === norm);
    if (!proj) return [];

    try {
      const headers = buildGitHubHeaders(repoFullName, false);
      const milestonesPromise = fetch(`https://api.github.com/repos/${repoFullName}/milestones?state=all&per_page=100`, { headers })
        .then((res) => (res.ok ? res.json() : []))
        .catch(() => []);

      const releasesPromise = fetch(`https://api.github.com/repos/${repoFullName}/releases?per_page=20`, { headers })
        .then((res) => (res.ok ? res.json() : []))
        .catch(() => []);

      const [milestonesData, releasesData] = await Promise.all([milestonesPromise, releasesPromise]);
      const newMilestones = [];

      if (Array.isArray(milestonesData)) {
        milestonesData.forEach((m) => {
          const dateStr = m.due_on
            ? m.due_on.slice(0, 10)
            : (m.closed_at ? m.closed_at.slice(0, 10) : (m.created_at ? m.created_at.slice(0, 10) : ''));
          if (dateStr) {
            newMilestones.push({
              id: `gh-m-${m.id}`,
              title: m.title || `Milestone #${m.number}`,
              date: dateStr,
              completed: (m.state || '').toLowerCase() === 'closed',
              openIssues: m.open_issues || 0,
              closedIssues: m.closed_issues || 0,
              dueOn: m.due_on || null,
              isGitHub: true
            });
          }
        });
      }

      if (Array.isArray(releasesData)) {
        releasesData.forEach((r) => {
          const relDate = r.published_at || r.created_at;
          if (relDate) {
            newMilestones.push({
              id: `gh-rel-${r.id}`,
              title: `Release ${r.tag_name || r.name || 'v1.0'}`,
              date: relDate.slice(0, 10),
              completed: true,
              isRelease: true,
              isGitHub: true
            });
          }
        });
      }

      // Preserve custom user-added local milestones
      const existingCustom = Array.isArray(proj.milestones)
        ? proj.milestones.filter((m) => !m.isGitHub && !m.id?.startsWith('gh-'))
        : [];

      // Combine and deduplicate by id
      const seenIds = new Set();
      const combined = [];
      [...existingCustom, ...newMilestones].forEach((item) => {
        if (!seenIds.has(item.id)) {
          seenIds.add(item.id);
          combined.push(item);
        }
      });

      proj.milestones = combined;
      proj.milestonesFetchedAt = Date.now();
      saveLocalState();
      return combined;
    } catch (err) {
      console.warn(`[ProgList] Failed to sync milestones for ${repoFullName}:`, err);
      return [];
    }
  }

  async function syncAllLinkedGitHubIssues(options = { showToast: false, force: false }) {
    if (!hasConnectedGitHubAccount()) {
      if (options.showToast) showToast('Connect a GitHub account in Settings first.');
      return { totalIssues: 0, syncedRepos: 0, failedRepos: 0 };
    }
    const linked = (state.projects || []).filter((p) => !p.isLocal && p.isLinked && p.fullName);
    if (linked.length === 0) {
      if (options.showToast) showToast('No GitHub repositories linked yet.');
      return { totalIssues: 0, syncedRepos: 0, failedRepos: 0 };
    }

    const allSpinIcon = document.getElementById('icon-sync-all-gh-issues');
    if (allSpinIcon) allSpinIcon.classList.add('spinning');
    const allSpinLabel = document.getElementById('btn-sync-all-gh-issues-label');
    if (allSpinLabel) allSpinLabel.textContent = 'Syncing...';

    let totalIssues = 0;
    let syncedRepos = 0;
    let failedRepos = 0;
    try {
      for (const proj of linked) {
        const resCount = await syncGitHubIssuesForRepo(proj.fullName, { showToast: false, force: !!options.force });
        if (resCount < 0) {
          failedRepos += 1;
        } else {
          syncedRepos += 1;
          totalIssues += resCount;
        }
      }
      if (options.showToast) {
        if (failedRepos > 0 && syncedRepos === 0) {
          const firstErr = Array.from(repoIssueSyncStatus.values()).find((v) => v && v.state === 'error');
          showToast(firstErr?.errorMessage || 'GitHub issue sync failed. Check OAuth token in Settings.');
        } else if (failedRepos > 0) {
          showToast(`Synced ${totalIssues} issues (${syncedRepos} ok, ${failedRepos} failed).`);
        } else {
          showToast(`Synced ${totalIssues} issues across ${syncedRepos} ${syncedRepos === 1 ? 'repo' : 'repos'}.`);
        }
      }
      return { totalIssues, syncedRepos, failedRepos };
    } finally {
      const latestAllSpinIcon = document.getElementById('icon-sync-all-gh-issues');
      if (latestAllSpinIcon) latestAllSpinIcon.classList.remove('spinning');
      const latestAllSpinLabel = document.getElementById('btn-sync-all-gh-issues-label');
      if (latestAllSpinLabel) latestAllSpinLabel.textContent = 'Sync Issues';
    }
  }

  async function pushTaskStatusToGitHub(task) {
    if (!task || !task.repoFullName || task.repoFullName.startsWith('local/') || !task.gitHubIssueNumber) return false;
    const isClosed = (task.statusRaw === 'completed' || task.statusRaw === 'cancelled');
    const stateReason = task.statusRaw === 'cancelled'
      ? 'not_planned'
      : (task.statusRaw === 'completed' ? 'completed' : 'reopened');

    task.gitHubIssueState = isClosed ? 'closed' : 'open';
    task.gitHubIssueStateReason = stateReason;

    const token = getGitHubTokenForRepo(task.repoFullName);
    if (!token) return false;

    try {
      const res = await fetch(`https://api.github.com/repos/${task.repoFullName}/issues/${task.gitHubIssueNumber}`, {
        method: 'PATCH',
        headers: buildGitHubHeaders(task.repoFullName, true),
        body: JSON.stringify({
          state: isClosed ? 'closed' : 'open',
          state_reason: stateReason
        })
      });
      return res.ok;
    } catch (err) {
      console.warn('[GitHubIssueSync] Failed to push issue status:', err);
      return false;
    }
  }

  async function createGitHubIssueForTask(task) {
    if (!task || !task.repoFullName || task.repoFullName.startsWith('local/') || task.gitHubIssueNumber) return false;
    const token = getGitHubTokenForRepo(task.repoFullName);
    if (!token) return false;

    const catLabel = (CATEGORY_MAP[task.categoryRaw] || {}).label || 'Feature';
    try {
      const res = await fetch(`https://api.github.com/repos/${task.repoFullName}/issues`, {
        method: 'POST',
        headers: buildGitHubHeaders(task.repoFullName, true),
        body: JSON.stringify({
          title: `[${catLabel}] ${task.title}`,
          body: task.taskDetails || ''
        })
      });
      if (!res.ok) return false;
      const created = await res.json();
      if (created && created.number) {
        const prefix = getProjectPrefix(task.repoFullName);
        task.gitHubIssueNumber = created.number;
        task.gitHubIssueEnabled = true;
        task.gitHubIssueState = created.state || 'open';
        task.gitHubIssueStateReason = created.state_reason || null;
        task.gitHubHTMLURL = created.html_url || `https://github.com/${task.repoFullName}/issues/${created.number}`;
        task.gitHubAuthor = created.user?.login || null;
        task.gitHubAuthorAvatarURL = created.user?.avatar_url || null;
        task.identifier = `${prefix}-${created.number}`;

        if (task.statusRaw === 'completed' || task.statusRaw === 'cancelled') {
          await pushTaskStatusToGitHub(task);
        }
        saveLocalState();
        renderApp();
        return true;
      }
      return false;
    } catch (err) {
      console.warn('[GitHubIssueSync] Failed creating GitHub issue:', err);
      return false;
    }
  }

  async function removeIssueFromGitHub(repoFullName, issueNumber) {
    if (!repoFullName || repoFullName.startsWith('local/') || !issueNumber) return false;
    markGitHubIssueDeleted(repoFullName, issueNumber);
    const token = getGitHubTokenForRepo(repoFullName);
    if (!token) return false;
    try {
      const res = await fetch(`https://api.github.com/repos/${repoFullName}/issues/${issueNumber}`, {
        method: 'PATCH',
        headers: buildGitHubHeaders(repoFullName, true),
        body: JSON.stringify({ state: 'closed', state_reason: 'not_planned' })
      });
      return res.ok;
    } catch (err) {
      return false;
    }
  }

  async function refreshSingleGitHubIssueStatus(taskId, showFeedback = true) {
    const task = (state.tasks || []).find((t) => t.id === taskId);
    if (!task || !task.repoFullName || task.repoFullName.startsWith('local/') || !task.gitHubIssueNumber) return;

    const refreshIcon = document.getElementById('drawer-refresh-issue-icon');
    if (refreshIcon) refreshIcon.classList.add('spinning');

    try {
      const url = `https://api.github.com/repos/${task.repoFullName}/issues/${task.gitHubIssueNumber}?_t=${Date.now()}`;
      const res = await fetch(url, {
        method: 'GET',
        headers: buildGitHubHeaders(task.repoFullName, false),
        cache: 'no-store'
      });
      if (!res.ok) {
        if (showFeedback) showToast('Failed to refresh GitHub issue status.');
        return;
      }
      const issue = await res.json();
      if (!issue || !issue.number) return;

      const isClosed = (issue.state || '').toLowerCase() === 'closed';
      const stateReason = issue.state_reason || null;
      const isNotPlanned = (stateReason || '').toLowerCase() === 'not_planned';

      task.gitHubIssueState = issue.state;
      task.gitHubIssueStateReason = stateReason;
      task.gitHubCommentsCount = issue.comments || 0;
      task.gitHubAuthor = issue.user?.login || task.gitHubAuthor;
      task.gitHubAuthorAvatarURL = issue.user?.avatar_url || task.gitHubAuthorAvatarURL;
      task.gitHubHTMLURL = issue.html_url || task.gitHubHTMLURL;
      task.gitHubClosedAt = issue.closed_at || null;
      if (Array.isArray(issue.labels)) {
        task.gitHubLabels = issue.labels.map((l) => ({ name: l.name || '', color: l.color || '8e8e93', description: l.description || '' })).filter((l) => l.name);
      }

      if (isClosed) {
        task.statusRaw = isNotPlanned ? 'cancelled' : 'completed';
      } else if (stateReason === 'reopened') {
        task.statusRaw = 'pending';
      }

      task.updatedAt = new Date().toISOString();
      saveLocalState();
      renderApp();
      if (state.editingTaskId === task.id) {
        openEditModal(task.id);
      }
      if (showFeedback) {
        const meta = getGitHubIssueStatusMeta(task);
        showToast(`GitHub #${issue.number}: ${meta.label}`);
      }
    } catch (err) {
      if (showFeedback) showToast('Could not reach GitHub API.');
    } finally {
      if (refreshIcon) refreshIcon.classList.remove('spinning');
    }
  }

  // --- Initial Seed Data (Matching SwiftData Defaults) ---
  const INITIAL_SEED_FOLDERS = [
    {
      id: GITHUB_FOLDER_ID,
      name: 'Github',
      iconName: 'github',
      colorHex: 'purple',
      isDefault: false,
      isGitHubFolder: true,
      sortOrder: 0,
      createdAt: new Date().toISOString()
    },
    {
      id: LOCAL_FOLDER_ID,
      name: 'Local',
      iconName: 'folder',
      colorHex: 'blue',
      isDefault: true,
      isGitHubFolder: false,
      sortOrder: 1,
      createdAt: new Date().toISOString()
    }
  ];

  const INITIAL_SEED_PROJECTS = [
    {
      id: 'b1000000-0000-0000-0000-000000000002',
      name: 'Personal',
      fullName: 'local/Personal',
      repoDescription: 'Personal projects and developer notes',
      owner: 'Local',
      isLocal: true,
      isLinked: false,
      folderId: LOCAL_FOLDER_ID,
      openIssuesCount: 0,
      status: 'inProgress',
      milestones: [],
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    }
  ];

  // Discovered GitHub repositories are loaded dynamically per user from GitHub API
  const INITIAL_KNOWN_GITHUB_REPOS = [];

  // --- Linear Cycles (2-Week Sprints) Architecture ---
  const DEFAULT_CYCLES = [
    {
      id: 'cycle-0',
      number: 0,
      name: 'Cycle 0',
      startDate: '2026-11-01T00:00:00.000Z',
      endDate: '2026-11-14T23:59:59.999Z',
      description: 'Foundation and architecture setup'
    },
    {
      id: 'cycle-1',
      number: 1,
      name: 'Cycle 1',
      startDate: '2026-11-15T00:00:00.000Z',
      endDate: '2026-11-29T23:59:59.999Z',
      description: 'Linear ergonomics & Apple HIG polish'
    },
    {
      id: 'cycle-2',
      number: 2,
      name: 'Cycle 2',
      startDate: '2026-11-30T00:00:00.000Z',
      endDate: '2026-12-14T23:59:59.999Z',
      description: 'Offline sync & performance enhancements'
    },
    {
      id: 'cycle-3',
      number: 3,
      name: 'Cycle 3',
      startDate: '2026-12-15T00:00:00.000Z',
      endDate: '2026-12-29T23:59:59.999Z',
      description: 'Multi-account collaboration & metrics'
    }
  ];

  const INITIAL_SEED_TASKS = [
    // --- Cycle 1: Active Sprint (20 Tasks: 14 Completed, 3 In Progress, 3 Pending = 70% Progress) ---
    {
      id: 'a1000000-0000-0000-0000-000000000001',
      title: 'Progressive Web App (PWA) Implementation for ProgList',
      taskDetails: 'Full offline support with Service Worker, Web Manifest, and bidirectional Firebase sync.',
      categoryRaw: 'feature',
      priorityRaw: 'urgent',
      statusRaw: 'inProgress',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 52,
      cycleId: 'cycle-1',
      dueDate: new Date(Date.now() + 8 * 3600 * 1000).toISOString(),
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000002',
      title: 'Bidirectional GitHub Issues & SwiftData Sync',
      taskDetails: 'Automatic status sync (open/closed) between SwiftData and GitHub API with intelligent adaptive polling.',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 42,
      cycleId: 'cycle-1',
      dueDate: new Date(Date.now() - 48 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 86400000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000003',
      title: 'Duplicate Prevention and Tombstone Self-Healing',
      taskDetails: 'Isolate title deduplication strictly to unlinked local tasks and protect independent GitHub issue tickets.',
      categoryRaw: 'bug',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 48,
      cycleId: 'cycle-1',
      dueDate: new Date(Date.now() - 96 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 172800000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000004',
      title: 'Apple HIG Design System & Locked Component Tokens',
      taskDetails: 'Establish .apple-card, .apple-btn, .apple-title and CSS custom property theme palette.',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 38,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 250000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000005',
      title: 'Native macOS Split View & iOS NavigationStack Parity',
      taskDetails: 'Provide authentic 270px Frosted vibrancy sidebar and detail pane navigation.',
      categoryRaw: 'feature',
      priorityRaw: 'medium',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 39,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 240000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000006',
      title: 'Service Worker Stale-While-Revalidate Offline Engine',
      taskDetails: 'Enable instant loading with zero network delay and background cache invalidation.',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 40,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 230000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000007',
      title: 'Dark/Light Theme Switching with Hardware Decoupling',
      taskDetails: 'Prevent internal UI color scheme toggles from polluting physical device video assets.',
      categoryRaw: 'fix',
      priorityRaw: 'low',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 220000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000008',
      title: 'GitHub OAuth & Multi-Account Token Store',
      taskDetails: 'Centralized account settings in AccountSettingsView with swipe actions.',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 41,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 210000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000009',
      title: 'Linear Keyboard Shortcuts (⌘K, C, S, P)',
      taskDetails: 'Keyboard-first navigation across all keyboard layouts (Greek and Latin codes).',
      categoryRaw: 'feature',
      priorityRaw: 'urgent',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 43,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 200000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000010',
      title: 'Adaptive GitHub Issues Polling & Rate-Limit Shield',
      taskDetails: 'Exponential backoff polling (3.5s to 15s) with scenePhase activity listener.',
      categoryRaw: 'fix',
      priorityRaw: 'medium',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 45,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 190000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000011',
      title: 'Dense Task Row Component with Custom Micro-Pickers',
      taskDetails: 'Linear-style row architecture with inline popovers and zero badge clutter.',
      categoryRaw: 'feature',
      priorityRaw: 'medium',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 46,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 180000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000012',
      title: 'Slide-Over Task Detail Drawer with Markdown Checklist',
      taskDetails: 'Interactive checklist checkboxes in Markdown preview and auto-saving title/notes.',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 47,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 170000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000013',
      title: 'Tombstone Architecture & Delete Propagation',
      taskDetails: 'Safeguard deleted tasks against re-surfacing during Firebase synchronization.',
      categoryRaw: 'bug',
      priorityRaw: 'high',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 49,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 160000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000014',
      title: 'Single Canonical .app macOS Build Script Integration',
      taskDetails: 'Auto-purge derived intermediate builds and maintain solely /Applications/ProgList.app.',
      categoryRaw: 'fix',
      priorityRaw: 'low',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 150000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000015',
      title: 'Last-Write-Wins (LWW) Cloud Conflict Resolution',
      taskDetails: 'Precise timestamp comparison during multi-cloud sync across Mac and iPhone.',
      categoryRaw: 'feature',
      priorityRaw: 'medium',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 50,
      cycleId: 'cycle-1',
      createdAt: new Date(Date.now() - 140000000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000016',
      title: 'Linear Cycles & 2-Week Sprint Engine with Burn-Down',
      taskDetails: 'Sleek progress bar, burn-down metrics, and 3 cycle states (Current, Upcoming, Previous).',
      categoryRaw: 'feature',
      priorityRaw: 'urgent',
      statusRaw: 'inProgress',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 56,
      cycleId: 'cycle-1',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000017',
      title: 'Automatic Sprint Rollover for Incomplete Tasks',
      taskDetails: 'Automatically transfer uncompleted tasks from ended cycles into the current cycle on launch.',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'inProgress',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 57,
      cycleId: 'cycle-1',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000018',
      title: 'LLM Prompt Context Export for Claude & ChatGPT',
      taskDetails: '1-click copy functionality of clean Markdown context for active sprint tasks.',
      categoryRaw: 'feature',
      priorityRaw: 'medium',
      statusRaw: 'pending',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      cycleId: 'cycle-1',
      dueDate: new Date(Date.now() - 36 * 3600 * 1000).toISOString(),
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000019',
      title: 'Security Vulnerability Audit & Token Encryption',
      taskDetails: 'Automated secret scrubbing and encrypted token storage in macOS Keychain.',
      categoryRaw: 'fix',
      priorityRaw: 'urgent',
      statusRaw: 'pending',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 55,
      cycleId: 'cycle-1',
      dueDate: new Date(Date.now() - 24 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 48 * 3600 * 1000).toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000020',
      title: 'Dynamic Intro Video Splash Asset Caching',
      taskDetails: 'Seamless cold-start video playback with hardware trait synchronization.',
      categoryRaw: 'feature',
      priorityRaw: 'low',
      statusRaw: 'pending',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      cycleId: 'cycle-1',
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    },

    // --- Cycle 0: Previous Completed Sprint Tasks ---
    {
      id: 'a1000000-0000-0000-0000-000000000021',
      title: 'Core SwiftData Database Model & CloudKit Schema',
      taskDetails: 'Foundational SwiftData schema with binary-compatible UUID identifiers.',
      categoryRaw: 'feature',
      priorityRaw: 'urgent',
      statusRaw: 'completed',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: 35,
      cycleId: 'cycle-0',
      createdAt: new Date('2026-11-05T09:00:00Z').toISOString(),
      updatedAt: new Date('2026-11-12T16:00:00Z').toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000022',
      title: 'Cross-Browser WebKit Haptic Feedback Vibrations',
      taskDetails: 'Implement navigator.vibrate haptic pulses for iOS Safari and PWA webviews.',
      categoryRaw: 'feature',
      priorityRaw: 'medium',
      statusRaw: 'pending',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      cycleId: 'cycle-0',
      createdAt: new Date('2026-11-10T11:00:00Z').toISOString(),
      updatedAt: new Date('2026-11-14T19:00:00Z').toISOString(),
      llmExportable: true
    },

    // --- Linear Triage / Inbox Initial Requests ---
    {
      id: 'a1000000-0000-0000-0000-000000000023',
      title: 'Customer Feedback: Support dark mode code block syntax highlighting',
      taskDetails: 'Multiple users noted that pre/code blocks in the drawer preview have low contrast against dark backgrounds.\n\n- [ ] Update inline code background opacity\n- [ ] Add copy button to code snippets\n- [ ] Test on iPhone Safari and macOS Chrome',
      categoryRaw: 'feature',
      priorityRaw: 'high',
      statusRaw: 'pending',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      isTriage: true,
      triageSource: 'Customer Portal',
      triageAuthor: 'Elena Rostova',
      assignee: null,
      createdAt: new Date(Date.now() - 3600000).toISOString(),
      updatedAt: new Date(Date.now() - 3600000).toISOString(),
      llmExportable: true
    },
    {
      id: 'a1000000-0000-0000-0000-000000000024',
      title: 'Bug Report: Rate-limit exponential backoff on GitHub API sync',
      taskDetails: 'Observed 403 secondary rate limit when polling 25+ repositories simultaneously on cold launch.\n\n```json\n{"status": 403, "error": "secondary_rate_limit"}\n```\n\nNeed to implement jittered exponential backoff: 3.5s -> 7s -> 14s.',
      categoryRaw: 'bug',
      priorityRaw: 'urgent',
      statusRaw: 'pending',
      repoFullName: 'local/Personal',
      gitHubIssueNumber: null,
      isTriage: true,
      triageSource: 'Sentry Alert',
      triageAuthor: 'System Monitor',
      assignee: null,
      createdAt: new Date(Date.now() - 7200000).toISOString(),
      updatedAt: new Date(Date.now() - 7200000).toISOString(),
      llmExportable: true
    }
  ];

  // --- Central Application State ---
  const state = {
    tasks: [],
    projects: [],
    folders: [],
    cycles: [],
    deletedTaskIds: [],
    deletedRepoIds: [],
    deletedFolderIds: [],
    deletedGitHubIssues: {},
    activeTriageTaskId: null,
    userProfile: {
      fullName: '',
      userHandle: '',
      userEmail: '',
      avatarColorHex: 'blue',
      customAvatarData: ''
    },
    gitHubAccounts: [],
    gitHubDiscoveredRepos: [],
    settings: {
      firebaseUrl: DEFAULT_FIREBASE_URL,
      firebaseAuthToken: '',
      webhookSecret: '',
      userEmail: '',
      autoSync: true,
      lastSyncTimestamp: Date.now() - 120000,
      llmGloballyEnabled: true
    },
    activeView: 'signin', // Default to sign-in/landing screen for unauthenticated visitors
    taskViewMode: 'list', // 'list' | 'board'
    focusedTaskId: null,
    activePopover: null,
    sidebarSelection: {
      type: 'folder',
      folderId: LOCAL_FOLDER_ID
    },
    mobileNavLevel: 'detail', // 'sidebar' | 'detail' (on compact screens)
    expandedFolders: {
      [LOCAL_FOLDER_ID]: true,
      [GITHUB_FOLDER_ID]: true
    },
    filters: {
      status: 'all', // 'all', 'pending', 'inProgress', 'completed'
      category: 'all',
      issue: 'all', // 'all', 'onlyIssues', 'openIssues', 'closedIssues'
      search: '',
      folderSearch: '',
      folderSort: 'pending', // 'pending', 'recent', 'name'
      sidebarSearch: '',
      cycleSearch: '',
      cycleStatusFilter: 'all',
      roadmapStatus: 'all',
      roadmapSearch: '',
      roadmapQuarter: 'all'
    },
    roadmapFocusedProjectFullName: null,
    roadmapScrubberPct: null,
    roadmapTimelineBounds: null,
    insights: {
      scope: 'all',
      timeRange: '30d'
    },
    isSyncing: false,
    syncStatus: 'idle',
    editingTaskId: null,
    deferredPrompt: null
  };

  // --- Strict Authentication State Check ---
  function isAuthenticated() {
    const email = (state.settings?.userEmail || '').trim();
    return email.length > 0 && email !== 'local_user' && email !== 'guest';
  }

  function hasConnectedGitHubAccount() {
    return Array.isArray(state.gitHubAccounts) && state.gitHubAccounts.length > 0;
  }

  function isGitHubRepoAccessible(projectOrFullName) {
    if (!projectOrFullName) return true;
    const isLocal = typeof projectOrFullName === 'string'
      ? projectOrFullName.startsWith('local/')
      : !!projectOrFullName.isLocal;
    if (isLocal) return true;
    return hasConnectedGitHubAccount();
  }

  function getAccessibleProjects() {
    return (state.projects || []).filter((p) => {
      if (!p) return false;
      if (p.isLocal) return true;
      return !!p.isLinked && hasConnectedGitHubAccount();
    });
  }

  function isTaskVisibleForActiveAccounts(task) {
    if (!task) return false;
    if (!task.repoFullName || task.repoFullName.startsWith('local/')) return true;
    return hasConnectedGitHubAccount();
  }

  function sanitizeUnconnectedLegacyGitHubSeed() {
    const hasTrialuvu = (state.gitHubAccounts || []).some(
      (a) => ((a.username || a.id || '').trim().toLowerCase() === 'trialuvu')
    );
    if (hasTrialuvu) return false;

    let changed = false;
    const legacySeedRepoId = 'b1000000-0000-0000-0000-000000000001';
    if (Array.isArray(state.projects)) {
      const beforeLen = state.projects.length;
      state.projects = state.projects.filter((p) => {
        if (!p) return false;
        if (p.id === legacySeedRepoId) return false;
        if (!hasConnectedGitHubAccount() && !p.isLocal && (p.fullName || '').toLowerCase() === 'trialuvu/proglist') {
          return false;
        }
        return true;
      });
      if (state.projects.length !== beforeLen) changed = true;
    }

    if (Array.isArray(state.gitHubDiscoveredRepos) && !hasConnectedGitHubAccount() && state.gitHubDiscoveredRepos.length > 0) {
      state.gitHubDiscoveredRepos = [];
      changed = true;
    }

    if (Array.isArray(state.tasks)) {
      state.tasks.forEach((t) => {
        if (t && t.id && t.id.startsWith('a1000000-0000-0000-0000-') && t.repoFullName === 'trialuvu/ProgList') {
          t.repoFullName = 'local/Personal';
          changed = true;
        }
      });
    }

    if (
      state.sidebarSelection &&
      state.sidebarSelection.type === 'project' &&
      !hasConnectedGitHubAccount() &&
      state.sidebarSelection.repoFullName &&
      !state.sidebarSelection.repoFullName.startsWith('local/')
    ) {
      state.sidebarSelection = { type: 'folder', folderId: GITHUB_FOLDER_ID };
      changed = true;
    }

    return changed;
  }

  // --- Firebase Auth SDK Instance (Tutorio Sign-In Parity) ---
  const FIREBASE_CONFIG = {
    apiKey: 'YOUR_FIREBASE_WEB_API_KEY',
    authDomain: 'your-project.firebaseapp.com',
    databaseURL: 'https://your-project-default-rtdb.firebaseio.com',
    projectId: 'your-firebase-project-id'
  };

  function getFirebaseAuthInstance() {
    if (typeof window.firebase === 'undefined' || !window.firebase.auth) return null;
    try {
      if (!window.firebase.apps.length) {
        window.firebase.initializeApp(FIREBASE_CONFIG);
        window.firebase.auth().setPersistence(window.firebase.auth.Auth.Persistence.LOCAL).catch(() => {});
      }
      return window.firebase.auth();
    } catch (err) {
      console.warn('[ProgList Firebase Auth] Init failed:', err);
      return null;
    }
  }

  function getFirebaseGitHubLinkAuthInstance() {
    if (typeof window.firebase === 'undefined' || !window.firebase.auth) return null;
    try {
      const existingApp = window.firebase.apps.find((a) => a.name === 'proglistGithubLink');
      const linkApp = existingApp || window.firebase.initializeApp(FIREBASE_CONFIG, 'proglistGithubLink');
      return linkApp.auth();
    } catch (err) {
      console.warn('[ProgList Firebase Auth] GitHub Link app init failed:', err);
      return null;
    }
  }

  // --- Utility Helpers ---
  function safeUUID() {
    if (typeof crypto !== 'undefined' && crypto.randomUUID) {
      return crypto.randomUUID();
    }
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function (c) {
      const r = (Math.random() * 16) | 0;
      const v = c === 'x' ? r : (r & 0x3) | 0x8;
      return v.toString(16);
    });
  }

  function safeUserKey(email) {
    const clean = (email || '').trim().toLowerCase();
    if (!clean) return 'default_user';
    return clean
      .replace(/@/g, '__at__')
      .replace(/\./g, '_')
      .replace(/\+/g, '_plus_')
      .replace(/\$/g, '_')
      .replace(/#/g, '_')
      .replace(/\[/g, '_')
      .replace(/\]/g, '_')
      .replace(/\//g, '_');
  }

  function generateSecureToken(len = 32) {
    if (typeof crypto !== 'undefined' && crypto.getRandomValues) {
      const bytes = new Uint8Array(Math.ceil(len / 2));
      crypto.getRandomValues(bytes);
      return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('').slice(0, len);
    }
    return safeUUID().replace(/-/g, '');
  }

  function ensureWebhookSecret(skipSave = false) {
    if (!state.settings.webhookSecret || state.settings.webhookSecret.trim().length < 16) {
      state.settings.webhookSecret = generateSecureToken(32);
      if (!skipSave) {
        saveLocalState();
      } else {
        try {
          localStorage.setItem(STORAGE_KEYS.SETTINGS, JSON.stringify(state.settings));
        } catch (e) {}
      }
    }
    return state.settings.webhookSecret;
  }

  function getFirebaseAuthQueryParam(hasQueryParams = false) {
    const token = (state.settings.firebaseAuthToken || '').trim();
    if (!token) return '';
    const prefix = hasQueryParams ? '&' : '?';
    return `${prefix}auth=${encodeURIComponent(token)}`;
  }

  function getSecureWebhookUrl() {
    const userEmail = state.settings.userEmail || DEFAULT_USER_EMAIL;
    const userKey = safeUserKey(userEmail);
    const dbUrl = (state.settings.firebaseUrl || DEFAULT_FIREBASE_URL).replace(/\/+$/, '');
    const secret = ensureWebhookSecret();
    return `${dbUrl}/users/${userKey}/incoming_webhooks/${secret}.json`;
  }

  function hapticFeedback() {
    if (navigator.vibrate) {
      try {
        navigator.vibrate(12);
      } catch (e) {}
    }
  }

  function escapeHtml(str) {
    if (!str) return '';
    return str
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#039;');
  }

  function sanitizeAvatarDataUrl(data) {
    if (!data || typeof data !== 'string') return '';
    const clean = data.trim();
    // Allow only safe base64 raster images (PNG, JPEG, WebP, GIF)
    if (/^data:image\/(png|jpe?g|webp|gif);base64,[A-Za-z0-9+/=]+$/i.test(clean)) {
      return clean;
    }
    // Allow secure HTTPS avatar image URLs (e.g. GitHub avatars)
    if (/^https:\/\/[^\s"'<>]+$/i.test(clean)) {
      return escapeHtml(clean);
    }
    return '';
  }

  function formatRelativeTime(dateInput) {
    if (!dateInput) return 'recently';
    const date = new Date(dateInput);
    if (isNaN(date.getTime())) return 'recently';
    const diffSec = Math.floor((Date.now() - date.getTime()) / 1000);

    if (diffSec < 60) return 'just now';
    if (diffSec < 3600) return `${Math.floor(diffSec / 60)}m ago`;
    if (diffSec < 86400) return `${Math.floor(diffSec / 3600)}h ago`;
    if (diffSec < 604800) return `${Math.floor(diffSec / 86400)}d ago`;
    return date.toLocaleDateString('en-US', { day: 'numeric', month: 'short' });
  }

  // --- Linear Cycles (Sprints) Helpers & Rollover Engine ---
  function getCycleStatus(cycle, now = new Date()) {
    if (!cycle || !cycle.startDate || !cycle.endDate) return 'upcoming';
    const s = new Date(cycle.startDate);
    const e = new Date(cycle.endDate);
    if (now < s) return 'upcoming';
    if (now > e) return 'previous';
    return 'current';
  }

  function formatCycleDateRange(startDateStr, endDateStr) {
    if (!startDateStr || !endDateStr) return '';
    const s = new Date(startDateStr);
    const e = new Date(endDateStr);
    const startMonth = s.toLocaleDateString('en-US', { month: 'short' });
    const endMonth = e.toLocaleDateString('en-US', { month: 'short' });
    if (startMonth === endMonth) {
      return `${startMonth} ${s.getDate()} – ${e.getDate()}`;
    }
    return `${startMonth} ${s.getDate()} – ${endMonth} ${e.getDate()}`;
  }

  function getCycleRemainingDays(cycle, now = new Date()) {
    if (!cycle || !cycle.endDate) return 0;
    const e = new Date(cycle.endDate);
    const diffMs = e.getTime() - now.getTime();
    if (diffMs <= 0) return 0;
    return Math.ceil(diffMs / (1000 * 60 * 60 * 24));
  }

  function getCurrentCycle() {
    const now = new Date();
    const cycles = state.cycles && state.cycles.length > 0 ? state.cycles : DEFAULT_CYCLES;
    const current = cycles.find((c) => getCycleStatus(c, now) === 'current');
    return current || null;
  }

  function getUpcomingCycles() {
    const now = new Date();
    const cycles = state.cycles && state.cycles.length > 0 ? state.cycles : DEFAULT_CYCLES;
    return cycles
      .filter((c) => getCycleStatus(c, now) === 'upcoming')
      .sort((a, b) => new Date(a.startDate) - new Date(b.startDate));
  }

  function getPreviousCycles() {
    const now = new Date();
    const cycles = state.cycles && state.cycles.length > 0 ? state.cycles : DEFAULT_CYCLES;
    return cycles
      .filter((c) => getCycleStatus(c, now) === 'previous')
      .sort((a, b) => new Date(b.startDate) - new Date(a.startDate));
  }

  function getCycleById(id) {
    if (!id) return null;
    const cycles = state.cycles && state.cycles.length > 0 ? state.cycles : DEFAULT_CYCLES;
    return cycles.find((c) => c.id === id) || null;
  }

  function getTasksForCycle(cycleId) {
    if (!cycleId) return [];
    return (state.tasks || []).filter((t) => t.cycleId === cycleId);
  }

  function getCycleStats(cycleId) {
    const cycle = getCycleById(cycleId);
    if (!cycle) {
      return { total: 0, completed: 0, inProgress: 0, pending: 0, percent: 0, daysRemaining: 0, summaryText: '0 tasks' };
    }
    const cycleTasks = getTasksForCycle(cycleId);
    const total = cycleTasks.length;
    const completed = cycleTasks.filter((t) => t.statusRaw === 'completed').length;
    const inProgress = cycleTasks.filter((t) => t.statusRaw === 'inProgress').length;
    const pending = cycleTasks.filter((t) => t.statusRaw === 'pending').length;
    const percent = total > 0 ? Math.round((completed / total) * 100) : 0;
    const daysRemaining = getCycleRemainingDays(cycle);
    const summaryText = `${completed}/${total} tasks completed (${percent}%) • ${daysRemaining} days remaining`;

    return { total, completed, inProgress, pending, percent, daysRemaining, summaryText, cycle };
  }

  function createCycle(name, startDateStr, endDateStr, description = '') {
    const cycles = state.cycles || [];
    const maxNum = cycles.reduce((max, c) => Math.max(max, c.number || 0), 0);
    const newCycle = {
      id: `cycle-${Date.now()}`,
      number: maxNum + 1,
      name: (name || `Cycle ${maxNum + 1}`).trim(),
      startDate: startDateStr,
      endDate: endDateStr,
      description: (description || '').trim()
    };
    cycles.push(newCycle);
    state.cycles = cycles;
    saveLocalState();
    renderApp();
    triggerAutoSync();
    return newCycle;
  }

  // --- Automatic Sprint Rollover Engine ---
  function checkAndPerformCycleRollover(quiet = true) {
    const now = new Date();
    const currentCycle = getCurrentCycle();
    if (!currentCycle) return 0;

    const cycles = state.cycles && state.cycles.length > 0 ? state.cycles : DEFAULT_CYCLES;
    const previousCycles = cycles.filter((c) => getCycleStatus(c, now) === 'previous');
    if (!previousCycles.length) return 0;

    const previousCycleIds = new Set(previousCycles.map((c) => c.id));
    let rolledOverCount = 0;

    (state.tasks || []).forEach((task) => {
      if (task.cycleId && previousCycleIds.has(task.cycleId)) {
        if (task.statusRaw !== 'completed' && task.statusRaw !== 'cancelled') {
          const fromCycleId = task.cycleId;
          task.rolledOverFrom = fromCycleId;
          task.cycleId = currentCycle.id;
          task.updatedAt = new Date().toISOString();
          rolledOverCount++;
        }
      }
    });

    if (rolledOverCount > 0) {
      saveLocalState();
      triggerAutoSync();
      if (!quiet) {
        showToast(`${rolledOverCount} incomplete tasks rolled over to ${currentCycle.name}`);
      }
    }
    return rolledOverCount;
  }

  // --- User-Scoped State Persistence Engine ---
  function getScopedStorageKey(baseKey, userEmail) {
    const email = (userEmail || state.settings?.userEmail || '').trim().toLowerCase();
    if (!email || email === 'guest' || email === 'local_user') {
      return baseKey;
    }
    return `${baseKey}_${safeUserKey(email)}`;
  }

  function loadLocalState() {
    try {
      const savedSettings = localStorage.getItem(STORAGE_KEYS.SETTINGS);
      if (savedSettings) {
        state.settings = { ...state.settings, ...JSON.parse(savedSettings) };
      }
      ensureWebhookSecret(true);

      const activeEmail = (state.settings?.userEmail || '').trim().toLowerCase();
      const isAuth = isAuthenticated();

      // Scoped storage keys (user-partitioned or local device keys)
      const scopedTasksKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.TASKS, activeEmail) : STORAGE_KEYS.TASKS;
      const scopedAccountsKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.GITHUB_ACCOUNTS, activeEmail) : STORAGE_KEYS.GITHUB_ACCOUNTS;
      const scopedFoldersKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.FOLDERS, activeEmail) : STORAGE_KEYS.FOLDERS;
      const scopedProjectsKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.PROJECTS, activeEmail) : STORAGE_KEYS.PROJECTS;
      const scopedCyclesKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.CYCLES, activeEmail) : STORAGE_KEYS.CYCLES;
      const scopedProfileKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.USER_PROFILE, activeEmail) : STORAGE_KEYS.USER_PROFILE;
      const scopedDeletedTasksKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.DELETED_TASKS, activeEmail) : STORAGE_KEYS.DELETED_TASKS;
      const scopedDeletedReposKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.DELETED_REPOS, activeEmail) : STORAGE_KEYS.DELETED_REPOS;
      const scopedDeletedFoldersKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.DELETED_FOLDERS, activeEmail) : STORAGE_KEYS.DELETED_FOLDERS;
      const scopedDeletedGhIssuesKey = isAuth ? getScopedStorageKey(STORAGE_KEYS.DELETED_GITHUB_ISSUES, activeEmail) : STORAGE_KEYS.DELETED_GITHUB_ISSUES;
      const scopedDiscoveredKey = isAuth ? getScopedStorageKey('proglist_discovered_repos', activeEmail) : 'proglist_discovered_repos';

      // Load GitHub accounts & discovered repos first so legacy sanitization knows connection state
      const savedAccounts = localStorage.getItem(scopedAccountsKey);
      try { state.gitHubAccounts = savedAccounts ? JSON.parse(savedAccounts) : []; } catch (e) { state.gitHubAccounts = []; }

      const savedDiscovered = localStorage.getItem(scopedDiscoveredKey);
      try { state.gitHubDiscoveredRepos = savedDiscovered ? JSON.parse(savedDiscovered) : []; } catch (e) { state.gitHubDiscoveredRepos = []; }

      let savedTasksRaw = localStorage.getItem(scopedTasksKey);
      let parsedTasks = null;
      try { parsedTasks = savedTasksRaw ? JSON.parse(savedTasksRaw) : null; } catch (e) {}
      state.tasks = (Array.isArray(parsedTasks) && parsedTasks.length > 0) ? parsedTasks : [...INITIAL_SEED_TASKS];

      // Ensure one-time initial seed of Linear Triage requests for existing workspaces
      const triageSeededKey = isAuth ? getScopedStorageKey('proglist_triage_seeded_v1', activeEmail) : 'proglist_triage_seeded_v1';
      if (!localStorage.getItem(triageSeededKey)) {
        const hasTriage = state.tasks.some((t) => t.isTriage);
        if (!hasTriage) {
          const triageSeeds = INITIAL_SEED_TASKS.filter((t) => t.isTriage);
          if (triageSeeds.length > 0) {
            state.tasks.unshift(...triageSeeds.map((t) => ({ ...t, id: safeUUID() })));
            localStorage.setItem(scopedTasksKey, JSON.stringify(state.tasks));
          }
        }
        localStorage.setItem(triageSeededKey, 'true');
      }

      let savedFoldersRaw = localStorage.getItem(scopedFoldersKey);
      let parsedFolders = null;
      try { parsedFolders = savedFoldersRaw ? JSON.parse(savedFoldersRaw) : null; } catch (e) {}
      state.folders = (Array.isArray(parsedFolders) && parsedFolders.length > 0) ? parsedFolders : [...INITIAL_SEED_FOLDERS];

      // Migrate folders to strictly: Github and Local
      let needsFolderSave = false;
      state.folders.forEach((f) => {
        if (f.id === LOCAL_FOLDER_ID && (f.name === 'Τοπικά Έργα' || f.name !== 'Local')) {
          f.name = 'Local';
          needsFolderSave = true;
        } else if (f.id === GITHUB_FOLDER_ID && (f.name === 'GitHub Repositories' || f.name !== 'Github')) {
          f.name = 'Github';
          needsFolderSave = true;
        }
      });
      // Ensure Github is first, then Local
      state.folders.sort((a, b) => {
        if (a.id === GITHUB_FOLDER_ID) return -1;
        if (b.id === GITHUB_FOLDER_ID) return 1;
        if (a.id === LOCAL_FOLDER_ID) return -1;
        if (b.id === LOCAL_FOLDER_ID) return 1;
        return 0;
      });
      if (needsFolderSave) {
        localStorage.setItem(scopedFoldersKey, JSON.stringify(state.folders));
      }

      let savedProjectsRaw = localStorage.getItem(scopedProjectsKey);
      let parsedProjects = null;
      try { parsedProjects = savedProjectsRaw ? JSON.parse(savedProjectsRaw) : null; } catch (e) {}
      state.projects = Array.isArray(parsedProjects) ? parsedProjects : [...INITIAL_SEED_PROJECTS];

      let needsProjectsSave = false;
      state.projects.forEach((p) => {
        if (p.name === 'Προσωπικό' || p.fullName === 'local/Προσωπικό') {
          p.name = 'Personal';
          p.fullName = 'local/Personal';
          p.repoDescription = 'Personal projects and developer notes';
          needsProjectsSave = true;
        }
        // Sanitize legacy dummy dates so dynamic date ingestion takes precedence
        if (!p.hasCustomDates && (p.startDate === '2026-10-01' || p.startDate === '2026-11-01')) {
          delete p.startDate;
          needsProjectsSave = true;
        }
        if (!p.hasCustomDates && (p.targetDate === '2026-12-31' || p.targetDate === '2027-02-28')) {
          delete p.targetDate;
          needsProjectsSave = true;
        }
        if (Array.isArray(p.milestones)) {
          const cleanedM = p.milestones.filter(m => m.id !== 'm-pers-1');
          if (cleanedM.length !== p.milestones.length) {
            p.milestones = cleanedM;
            needsProjectsSave = true;
          }
        } else {
          p.milestones = [];
          needsProjectsSave = true;
        }
        // Sync GitHub creation date & activity timestamps from discovered repos if missing
        if (!p.isLocal) {
          const meta = (state.gitHubDiscoveredRepos || []).find(r => (r.fullName || '').toLowerCase() === (p.fullName || '').toLowerCase());
          if (meta) {
            if (meta.repoCreatedAt && (!p.repoCreatedAt || p.repoCreatedAt !== meta.repoCreatedAt)) {
              p.repoCreatedAt = meta.repoCreatedAt;
              p.createdAt = meta.repoCreatedAt;
              needsProjectsSave = true;
            }
            if (meta.pushedAt && !p.pushedAt) {
              p.pushedAt = meta.pushedAt;
              needsProjectsSave = true;
            }
            if (meta.repoUpdatedAt && !p.repoUpdatedAt) {
              p.repoUpdatedAt = meta.repoUpdatedAt;
              needsProjectsSave = true;
            }
            if (meta.isArchived !== undefined && p.isArchived !== meta.isArchived) {
              p.isArchived = meta.isArchived;
              needsProjectsSave = true;
            }
          }
        }
        if (!p.status) {
          p.status = 'inProgress';
          needsProjectsSave = true;
        }
      });

      // Migrate legacy tasks
      let needsTasksSave = false;
      state.tasks.forEach((t) => {
        if (t.repoFullName === 'local/Προσωπικό') {
          t.repoFullName = 'local/Personal';
          needsTasksSave = true;
        }
        if (t.id === 'a1000000-0000-0000-0000-000000000001' && !t.dueDate) {
          t.dueDate = new Date(Date.now() + 8 * 3600 * 1000).toISOString();
          needsTasksSave = true;
        }
      });

      if (sanitizeUnconnectedLegacyGitHubSeed()) {
        needsProjectsSave = true;
        needsTasksSave = true;
      }

      if (needsProjectsSave) {
        localStorage.setItem(scopedProjectsKey, JSON.stringify(state.projects));
        localStorage.setItem(scopedDiscoveredKey, JSON.stringify(state.gitHubDiscoveredRepos));
      }

      if (ensureTaskIdentifiers()) {
        needsTasksSave = true;
      }
      if (needsTasksSave) {
        localStorage.setItem(scopedTasksKey, JSON.stringify(state.tasks));
      }

      const savedDeletedTasks = localStorage.getItem(scopedDeletedTasksKey);
      state.deletedTaskIds = savedDeletedTasks ? JSON.parse(savedDeletedTasks) : [];

      const savedDeletedRepos = localStorage.getItem(scopedDeletedReposKey);
      state.deletedRepoIds = savedDeletedRepos ? JSON.parse(savedDeletedRepos) : [];

      const savedDeletedFolders = localStorage.getItem(scopedDeletedFoldersKey);
      state.deletedFolderIds = savedDeletedFolders ? JSON.parse(savedDeletedFolders) : [];

      const savedDeletedGhIssues = localStorage.getItem(scopedDeletedGhIssuesKey);
      try { state.deletedGitHubIssues = savedDeletedGhIssues ? JSON.parse(savedDeletedGhIssues) : {}; } catch (e) { state.deletedGitHubIssues = {}; }

      const savedProfile = localStorage.getItem(scopedProfileKey);
      if (savedProfile) {
        state.userProfile = { ...state.userProfile, ...JSON.parse(savedProfile) };
      }

      const savedSelection = localStorage.getItem(STORAGE_KEYS.SIDEBAR_SELECTION);
      if (savedSelection) {
        try {
          state.sidebarSelection = JSON.parse(savedSelection);
        } catch (e) {
          state.sidebarSelection = { type: 'folder', folderId: LOCAL_FOLDER_ID };
        }
      }
      if (state.sidebarSelection && state.sidebarSelection.repoFullName === 'local/Προσωπικό') {
        state.sidebarSelection.repoFullName = 'local/Personal';
        localStorage.setItem(STORAGE_KEYS.SIDEBAR_SELECTION, JSON.stringify(state.sidebarSelection));
      }

      const savedCycles = localStorage.getItem(scopedCyclesKey);
      state.cycles = savedCycles ? JSON.parse(savedCycles) : DEFAULT_CYCLES;

      checkAndPerformCycleRollover(true);

      const savedTaskViewMode = localStorage.getItem(STORAGE_KEYS.TASK_VIEW_MODE);
      if (savedTaskViewMode === 'list' || savedTaskViewMode === 'board') {
        state.taskViewMode = savedTaskViewMode;
      }

      const savedView = localStorage.getItem(STORAGE_KEYS.ACTIVE_VIEW);
      if (isAuthenticated()) {
        state.activeView = savedView && savedView !== 'signin' ? savedView : 'app';
      } else {
        state.activeView = savedView === 'app' ? 'app' : 'signin';
      }
      localStorage.setItem(STORAGE_KEYS.ACTIVE_VIEW, state.activeView);
    } catch (e) {
      console.warn('[ProgList] Error loading local state:', e);
      state.tasks = INITIAL_SEED_TASKS;
      state.folders = INITIAL_SEED_FOLDERS;
      state.projects = INITIAL_SEED_PROJECTS;
      state.cycles = DEFAULT_CYCLES;
    }
  }

  function saveLocalState() {
    try {
      const activeEmail = (state.settings?.userEmail || '').trim().toLowerCase();
      localStorage.setItem(STORAGE_KEYS.SETTINGS, JSON.stringify(state.settings));
      localStorage.setItem(STORAGE_KEYS.ACTIVE_VIEW, state.activeView);
      localStorage.setItem(STORAGE_KEYS.TASK_VIEW_MODE, state.taskViewMode);
      localStorage.setItem(STORAGE_KEYS.SIDEBAR_SELECTION, JSON.stringify(state.sidebarSelection));

      if (activeEmail && isAuthenticated()) {
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.TASKS, activeEmail), JSON.stringify(state.tasks));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.FOLDERS, activeEmail), JSON.stringify(state.folders));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.PROJECTS, activeEmail), JSON.stringify(state.projects));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.CYCLES, activeEmail), JSON.stringify(state.cycles));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.DELETED_TASKS, activeEmail), JSON.stringify(state.deletedTaskIds));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.DELETED_REPOS, activeEmail), JSON.stringify(state.deletedRepoIds));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.DELETED_FOLDERS, activeEmail), JSON.stringify(state.deletedFolderIds));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.DELETED_GITHUB_ISSUES, activeEmail), JSON.stringify(state.deletedGitHubIssues || {}));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.USER_PROFILE, activeEmail), JSON.stringify(state.userProfile));
        localStorage.setItem(getScopedStorageKey(STORAGE_KEYS.GITHUB_ACCOUNTS, activeEmail), JSON.stringify(state.gitHubAccounts));
        localStorage.setItem(getScopedStorageKey('proglist_discovered_repos', activeEmail), JSON.stringify(state.gitHubDiscoveredRepos));
      } else {
        localStorage.setItem(STORAGE_KEYS.TASKS, JSON.stringify(state.tasks));
        localStorage.setItem(STORAGE_KEYS.FOLDERS, JSON.stringify(state.folders));
        localStorage.setItem(STORAGE_KEYS.PROJECTS, JSON.stringify(state.projects));
        localStorage.setItem(STORAGE_KEYS.CYCLES, JSON.stringify(state.cycles));
        localStorage.setItem(STORAGE_KEYS.USER_PROFILE, JSON.stringify(state.userProfile));
        localStorage.setItem(STORAGE_KEYS.GITHUB_ACCOUNTS, JSON.stringify(state.gitHubAccounts));
      }
    } catch (e) {
      console.warn('[ProgList] Error saving local state:', e);
    }
  }

  // --- Cloud Sync Engine (Firebase Realtime Database Parity) ---
  let syncDebounceTimer = null;
  function triggerAutoSync(delay = 400) {
    if (!state.settings.autoSync) return;
    clearTimeout(syncDebounceTimer);
    syncDebounceTimer = setTimeout(() => {
      syncWithCloud();
    }, delay);
  }

  // --- Incoming Webhooks & Linear Asks Ingestion ---
  async function ingestIncomingWebhooks(silent = true) {
    const userEmail = state.settings.userEmail || DEFAULT_USER_EMAIL;
    const userKey = safeUserKey(userEmail);
    const dbUrl = (state.settings.firebaseUrl || DEFAULT_FIREBASE_URL).replace(/\/+$/, '');
    const secret = ensureWebhookSecret();
    const authQuery = getFirebaseAuthQueryParam();
    const endpoint = `${dbUrl}/users/${userKey}/incoming_webhooks/${secret}.json${authQuery}`;

    try {
      const res = await fetch(endpoint, {
        method: 'GET',
        headers: { 'Cache-Control': 'no-cache' }
      });
      if (!res.ok) return 0;
      const data = await res.json();
      if (!data || typeof data !== 'object') {
        if (!silent) showToast('No pending incoming webhooks.');
        return 0;
      }

      let createdCount = 0;
      const entries = Object.entries(data);
      for (const [key, payload] of entries) {
        if (!payload) continue;
        let title = '';
        let details = '';
        let category = 'feature';
        let priority = 'medium';

        if (typeof payload === 'string') {
          title = payload;
        } else {
          title = payload.title || payload.text || payload.content || payload.task || payload.message || '';
          details = payload.taskDetails || payload.details || payload.description || '';
          if (payload.user_name || payload.channel_name) {
            details = (details ? details + '\n' : '') + `Via Slack: @${payload.user_name || 'user'} #${payload.channel_name || 'general'}`;
          }
          if (payload.author && payload.author.username) {
            details = (details ? details + '\n' : '') + `Via Discord: @${payload.author.username}`;
          }
          if (payload.category) {
            const c = String(payload.category).toLowerCase();
            if (['feature', 'bug', 'refactor', 'documentation'].includes(c)) category = c;
          }
          if (payload.priority) {
            const p = String(payload.priority).toLowerCase();
            if (['low', 'medium', 'high'].includes(p)) priority = p;
          }
        }

        if (title.trim()) {
          const newTask = {
            id: safeUUID(),
            title: title.trim(),
            taskDetails: details.trim(),
            categoryRaw: category,
            priorityRaw: priority,
            statusRaw: 'pending',
            repoFullName: (payload && (payload.repo || payload.repoFullName)) || getActiveOrFirstRepoName(),
            gitHubIssueNumber: null,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
            llmExportable: true
          };
          state.tasks.unshift(newTask);
          createdCount++;
        }

        // Delete processed item from Firebase
        try {
          await fetch(`${dbUrl}/users/${userKey}/incoming_webhooks/${secret}/${key}.json${authQuery}`, {
            method: 'DELETE'
          });
        } catch (delErr) {
          console.warn('[ProgList Webhooks] Could not delete processed item:', delErr);
        }
      }

      if (createdCount > 0) {
        saveLocalState();
        renderApp();
        triggerAutoSync();
        showToast(`📥 Ingested ${createdCount} task${createdCount > 1 ? 's' : ''} from Webhook!`);
      } else if (!silent) {
        showToast('No pending incoming webhooks.');
      }
      return createdCount;
    } catch (err) {
      console.warn('[ProgList Webhooks] Ingest error:', err);
      if (!silent) showToast('Webhook endpoint unreachable.');
      return 0;
    }
  }

  async function syncWithCloud() {
    if (!isAuthenticated() || state.isSyncing) return;
    const userKey = safeUserKey(state.settings.userEmail);
    const dbUrl = (state.settings.firebaseUrl || DEFAULT_FIREBASE_URL).replace(/\/+$/, '');
    const authQuery = getFirebaseAuthQueryParam();
    const endpoint = `${dbUrl}/users/${userKey}/proglist_payload.json${authQuery}`;

    setSyncStatus('syncing', 'Syncing...');

    try {
      // 1. Fetch remote payload
      const response = await fetch(endpoint, {
        method: 'GET',
        headers: { 'Cache-Control': 'no-cache' }
      });

      let remotePayload = null;
      if (response.ok) {
        remotePayload = await response.json();
      }

      let needsUpload = false;

      // Reconcile Folders
      const deletedFolderSet = new Set(state.deletedFolderIds);
      if (remotePayload && Array.isArray(remotePayload.deletedFolderIds)) {
        remotePayload.deletedFolderIds.forEach((id) => deletedFolderSet.add(id));
        state.deletedFolderIds = Array.from(deletedFolderSet);
      }

      if (remotePayload && Array.isArray(remotePayload.folders)) {
        const folderMap = new Map();
        state.folders.forEach((f) => folderMap.set(f.id, f));

        remotePayload.folders.forEach((rf) => {
          if (!rf || !rf.id || deletedFolderSet.has(rf.id)) return;
          const lf = folderMap.get(rf.id);
          if (!lf) {
            state.folders.push(rf);
            folderMap.set(rf.id, rf);
          } else {
            Object.assign(lf, rf);
          }
        });
      }
      state.folders = state.folders.filter((f) => !deletedFolderSet.has(f.id));

      // Reconcile Projects
      const deletedRepoSet = new Set(state.deletedRepoIds);
      if (remotePayload && Array.isArray(remotePayload.deletedRepoIds)) {
        remotePayload.deletedRepoIds.forEach((id) => deletedRepoSet.add(id));
        state.deletedRepoIds = Array.from(deletedRepoSet);
      }

      const remoteAllProjects = [];
      if (remotePayload) {
        if (Array.isArray(remotePayload.linkedRepos)) remoteAllProjects.push(...remotePayload.linkedRepos);
        if (Array.isArray(remotePayload.localProjects)) remoteAllProjects.push(...remotePayload.localProjects);
      }

      if (remoteAllProjects.length > 0) {
        const projectMap = new Map();
        state.projects.forEach((p) => projectMap.set(p.fullName || p.id, p));

        const remoteProjectKeys = new Set();
        remoteAllProjects.forEach((rp) => {
          if (!rp || deletedRepoSet.has(rp.id)) return;
          const key = rp.fullName || rp.id;
          remoteProjectKeys.add(key);
          const lp = projectMap.get(key);
          if (!lp) {
            state.projects.push(rp);
            projectMap.set(key, rp);
          } else {
            const rTime = new Date(rp.updatedAt || 0).getTime();
            const lTime = new Date(lp.updatedAt || 0).getTime();
            if (rTime > lTime) {
              Object.assign(lp, rp);
            } else if (lTime > rTime) {
              needsUpload = true;
            }
          }
        });

        state.projects.forEach((lp) => {
          if (!lp || deletedRepoSet.has(lp.id)) return;
          const key = lp.fullName || lp.id;
          if (!remoteProjectKeys.has(key)) {
            needsUpload = true;
          }
        });
      } else if ((state.projects || []).some((p) => p && !deletedRepoSet.has(p.id))) {
        needsUpload = true;
      }
      state.projects = state.projects.filter((p) => !deletedRepoSet.has(p.id));

      // Reconcile Tasks with Last-Write-Wins (LWW)
      const deletedTaskSet = new Set(state.deletedTaskIds);
      if (remotePayload && Array.isArray(remotePayload.deletedTaskIds)) {
        remotePayload.deletedTaskIds.forEach((id) => deletedTaskSet.add(id));
        state.deletedTaskIds = Array.from(deletedTaskSet);
      }

      if (remotePayload && Array.isArray(remotePayload.tasks)) {
        const localTaskMap = new Map();
        state.tasks.forEach((t) => localTaskMap.set(t.id, t));

        remotePayload.tasks.forEach((remoteTask) => {
          if (!remoteTask || !remoteTask.id || deletedTaskSet.has(remoteTask.id)) return;

          const localTask = localTaskMap.get(remoteTask.id);
          if (!localTask) {
            state.tasks.push(remoteTask);
            localTaskMap.set(remoteTask.id, remoteTask);
          } else {
            const remoteTime = new Date(remoteTask.updatedAt || 0).getTime();
            const localTime = new Date(localTask.updatedAt || 0).getTime();
            if (remoteTime > localTime) {
              Object.assign(localTask, remoteTask);
            } else if (localTime > remoteTime) {
              needsUpload = true;
            }
          }
        });

        state.tasks.forEach((t) => {
          if (!deletedTaskSet.has(t.id)) {
            const inRemote = remotePayload.tasks.some((rt) => rt.id === t.id);
            if (!inRemote) needsUpload = true;
          }
        });
      } else {
        needsUpload = true;
      }
      state.tasks = state.tasks.filter((t) => !deletedTaskSet.has(t.id));

      // Ensure all tasks have permanent Linear Issue Identifiers
      if (ensureTaskIdentifiers()) {
        needsUpload = true;
      }

      // Remove legacy hardcoded seed repo if no matching GitHub account is connected
      if (sanitizeUnconnectedLegacyGitHubSeed()) {
        needsUpload = true;
      }

      // Reconcile Deleted GitHub Issues Tombstones
      if (!state.deletedGitHubIssues || typeof state.deletedGitHubIssues !== 'object') {
        state.deletedGitHubIssues = {};
      }
      if (remotePayload && remotePayload.deletedGitHubIssues && typeof remotePayload.deletedGitHubIssues === 'object') {
        Object.keys(remotePayload.deletedGitHubIssues).forEach((repoKey) => {
          const remoteArr = Array.isArray(remotePayload.deletedGitHubIssues[repoKey]) ? remotePayload.deletedGitHubIssues[repoKey] : [];
          const localArr = Array.isArray(state.deletedGitHubIssues[repoKey]) ? state.deletedGitHubIssues[repoKey] : [];
          state.deletedGitHubIssues[repoKey] = Array.from(new Set([...localArr, ...remoteArr]));
        });
      }

      // Reconcile User Profile
      if (remotePayload && remotePayload.userProfile) {
        state.userProfile = { ...state.userProfile, ...remotePayload.userProfile };
      }

      // 3. Upload payload if local has newer changes
      if (needsUpload) {
        const payloadToUpload = {
          version: 2,
          lastSyncTimestamp: new Date().toISOString(),
          deviceName: 'ProgList PWA (' + (navigator.platform || 'Web') + ')',
          tasks: state.tasks,
          folders: state.folders,
          linkedRepos: state.projects.filter((p) => !p.isLocal && p.isLinked),
          localProjects: state.projects.filter((p) => p.isLocal),
          deletedTaskIds: state.deletedTaskIds,
          deletedRepoIds: state.deletedRepoIds,
          deletedFolderIds: state.deletedFolderIds,
          deletedGitHubIssues: state.deletedGitHubIssues,
          userProfile: state.userProfile
        };

        const putResponse = await fetch(endpoint, {
          method: 'PUT',
          headers: { 'Content-Type': 'application/json; charset=utf-8' },
          body: JSON.stringify(payloadToUpload)
        });

        if (!putResponse.ok) {
          throw new Error(`HTTP ${putResponse.status}`);
        }
      }

      // Reconcile and ingest incoming webhooks (Linear Asks)
      await ingestIncomingWebhooks(true);

      // Sync GitHub Issues (Open, Closed, Not Planned) for all connected linked repositories
      syncAllLinkedGitHubIssues({ showToast: false, force: false });

      // Linear Git Workflow: scan GitHub commits and PRs for auto-close
      scanGitHubForAutoClose({ showNotification: false, force: false });

      state.settings.lastSyncTimestamp = new Date().toISOString();
      saveLocalState();
      renderApp();
      setSyncStatus('success', 'Synced');
    } catch (err) {
      console.warn('[ProgList CloudSync] Sync error:', err);
      setSyncStatus('error', 'Offline / Error');
    }
  }

  function setSyncStatus(status, text) {
    state.syncStatus = status;
    state.isSyncing = status === 'syncing';

    const syncIndicator = document.getElementById('sync-indicator');
    const syncText = document.getElementById('sync-text');
    const syncBtn = document.getElementById('sync-now-btn');
    const sidebarSyncDot = document.getElementById('sidebar-sync-indicator');

    if (syncIndicator && syncText) {
      syncIndicator.className = `status-dot ${status}`;
      syncText.textContent = text;
    }

    if (sidebarSyncDot) {
      sidebarSyncDot.className = `status-dot ${status}`;
    }

    if (syncBtn) {
      syncBtn.classList.toggle('spinning', status === 'syncing');
    }

    if (status === 'success' || status === 'error') {
      setTimeout(() => {
        if (state.syncStatus === status) {
          const timeStr = state.settings.lastSyncTimestamp
            ? new Date(state.settings.lastSyncTimestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
            : '';
          if (syncText) syncText.textContent = timeStr ? `Synced ${timeStr}` : 'Ready';
        }
      }, 3500);
    }
  }

  // --- Task CRUD Operations ---
  function toggleTaskStatus(taskId) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    hapticFeedback();

    if (task.statusRaw === 'pending') {
      task.statusRaw = 'inProgress';
    } else if (task.statusRaw === 'inProgress') {
      task.statusRaw = 'completed';
    } else if (task.statusRaw === 'completed') {
      task.statusRaw = 'cancelled';
    } else {
      task.statusRaw = 'pending';
    }

    task.updatedAt = new Date().toISOString();
    saveLocalState();
    renderApp();
    pushTaskStatusToGitHub(task);
    triggerAutoSync();
  }

  function moveTaskToStatus(taskId, targetStatus) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task || task.statusRaw === targetStatus) return;

    hapticFeedback();
    task.statusRaw = targetStatus;
    task.updatedAt = new Date().toISOString();
    saveLocalState();
    renderApp();
    pushTaskStatusToGitHub(task);
    triggerAutoSync();
    const stat = STATUS_MAP[targetStatus] || { label: targetStatus };
    showToast(`Task moved to ${stat.label}`);
  }

  function setTaskViewMode(mode) {
    if (mode !== 'list' && mode !== 'board') return;
    if (state.taskViewMode === mode) return;
    state.taskViewMode = mode;
    saveLocalState();
    hapticFeedback();
    renderDetailPane();
    showToast(mode === 'board' ? 'Switched to Board View (⌘2)' : 'Switched to List View (⌘1)');
  }

  function createTask(taskData) {
    const currentCycle = getCurrentCycle();
    const repoFullName = taskData.repoFullName || getActiveOrFirstRepoName();
    const identifier = getNextTaskIdentifier(repoFullName);
    const isLocalRepo = !repoFullName || repoFullName.startsWith('local/');
    const isTriage = taskData.isTriage === true;
    const explicitIssueNum = taskData.gitHubIssueNumber ? parseInt(taskData.gitHubIssueNumber, 10) : null;
    const validIssueNum = (explicitIssueNum && !isNaN(explicitIssueNum) && explicitIssueNum > 0) ? explicitIssueNum : null;

    const newTask = {
      id: safeUUID(),
      title: taskData.title.trim(),
      taskDetails: (taskData.taskDetails || '').trim(),
      categoryRaw: taskData.categoryRaw || 'feature',
      priorityRaw: taskData.priorityRaw || 'low',
      statusRaw: taskData.statusRaw || 'pending',
      repoFullName: repoFullName,
      identifier: identifier,
      cycleId: taskData.cycleId !== undefined ? taskData.cycleId : (currentCycle ? currentCycle.id : null),
      gitHubIssueNumber: validIssueNum,
      gitHubIssueEnabled: !isLocalRepo && taskData.gitHubIssueEnabled !== false,
      gitHubIssueState: validIssueNum ? (taskData.gitHubIssueState || ((taskData.statusRaw === 'completed' || taskData.statusRaw === 'cancelled') ? 'closed' : 'open')) : null,
      gitHubIssueStateReason: taskData.gitHubIssueStateReason || null,
      gitHubLabels: Array.isArray(taskData.gitHubLabels) ? taskData.gitHubLabels : [],
      dueDate: taskData.dueDate || null,
      isTriage: isTriage,
      triageSource: taskData.triageSource || (isTriage ? 'User Input' : null),
      triageAuthor: taskData.triageAuthor || (isTriage ? (state.userProfile.fullName || 'User') : null),
      assignee: taskData.assignee || null,
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: taskData.llmExportable !== false
    };

    state.tasks.unshift(newTask);
    if (isTriage) {
      state.activeTriageTaskId = newTask.id;
    }
    saveLocalState();
    renderApp();
    if (!isLocalRepo && newTask.gitHubIssueEnabled && !newTask.gitHubIssueNumber && !isTriage) {
      createGitHubIssueForTask(newTask);
    }
    triggerAutoSync();
    showToast(isTriage ? 'Incoming request queued in Triage!' : `Task ${identifier} created successfully!`);
  }

  function updateTask(taskId, updates, showNotification = true) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    const prevStatus = task.statusRaw;
    Object.assign(task, updates);
    task.updatedAt = new Date().toISOString();
    saveLocalState();
    renderApp();
    if ('statusRaw' in updates && updates.statusRaw !== prevStatus) {
      pushTaskStatusToGitHub(task);
    }
    triggerAutoSync();
    if (showNotification) {
      showToast('Changes saved successfully!');
    }
  }

  function deleteTask(taskId) {
    const index = state.tasks.findIndex((t) => t.id === taskId);
    if (index === -1) return;

    const task = state.tasks[index];
    if (task && task.repoFullName && !task.repoFullName.startsWith('local/') && task.gitHubIssueNumber) {
      removeIssueFromGitHub(task.repoFullName, task.gitHubIssueNumber);
    }

    state.deletedTaskIds.push(taskId);
    state.tasks.splice(index, 1);
    saveLocalState();
    renderApp();
    triggerAutoSync();
    showToast('Task deleted.');
  }

  // --- Project & Folder CRUD Operations ---
  function createProject(projectData) {
    const isLocal = projectData.isLocal !== false;
    const cleanName = projectData.name.trim();
    const activeGh = (state.gitHubAccounts || []).find((a) => a.isActive) || (state.gitHubAccounts && state.gitHubAccounts[0]);
    const defaultOwner = activeGh ? activeGh.username : 'github';
    const fullName = isLocal ? `local/${cleanName}` : (projectData.fullName || `${defaultOwner}/${cleanName}`).trim();

    const newProject = {
      id: safeUUID(),
      name: cleanName,
      fullName: fullName,
      repoDescription: (projectData.description || '').trim(),
      owner: isLocal ? 'Local' : (fullName.includes('/') ? fullName.split('/')[0] : defaultOwner),
      isLocal: isLocal,
      isLinked: !isLocal,
      folderId: projectData.folderId || (isLocal ? LOCAL_FOLDER_ID : GITHUB_FOLDER_ID),
      openIssuesCount: 0,
      startDate: projectData.startDate || new Date().toISOString().slice(0, 10),
      targetDate: projectData.targetDate || new Date(Date.now() + 60 * 86400000).toISOString().slice(0, 10),
      status: projectData.status || 'planned',
      milestones: projectData.milestones || [],
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString()
    };

    state.projects.push(newProject);
    saveLocalState();
    renderApp();
    triggerAutoSync();
    showToast(`Project "${cleanName}" created!`);
  }

  async function renameProject(repoFullName) {
    const project = (state.projects || []).find((p) => p && p.fullName === repoFullName);
    if (!project || !project.isLocal) return;

    const newNameRaw = await showPrompt({
      title: 'Rename Project',
      message: `Enter a new name for "${project.name}":`,
      placeholder: 'Project name',
      defaultValue: project.name,
      confirmText: 'Save',
      cancelText: 'Cancel'
    });
    if (!newNameRaw) return;
    const cleanName = newNameRaw.trim();
    if (!cleanName || cleanName === project.name) return;

    const oldFullName = project.fullName;
    const newFullName = `local/${cleanName}`;
    const duplicate = (state.projects || []).some(
      (p) => p && p.id !== project.id && (p.fullName || '').toLowerCase() === newFullName.toLowerCase()
    );
    if (duplicate) {
      showToast(`A project named "${cleanName}" already exists.`);
      return;
    }

    project.name = cleanName;
    project.fullName = newFullName;
    project.updatedAt = new Date().toISOString();

    (state.tasks || []).forEach((t) => {
      if (t && t.repoFullName === oldFullName) {
        t.repoFullName = newFullName;
        t.updatedAt = new Date().toISOString();
      }
    });

    if (state.sidebarSelection && state.sidebarSelection.type === 'project' && state.sidebarSelection.repoFullName === oldFullName) {
      state.sidebarSelection.repoFullName = newFullName;
    }

    saveLocalState();
    renderApp();
    triggerAutoSync();
    hapticFeedback();
    showToast(`Project renamed to "${cleanName}"`);
  }

  async function unlinkGitHubProject(repoFullName) {
    const project = (state.projects || []).find((p) => p && p.fullName === repoFullName && !p.isLocal);
    if (!project) return;
    const confirmedUnlink = await showConfirm({
      title: 'Unlink Repository',
      message: `Unlink "${project.fullName}" from ProgList? Your issues on GitHub remain untouched.`,
      confirmText: 'Unlink',
      cancelText: 'Cancel',
      isDestructive: false,
      icon: 'warning'
    });
    if (!confirmedUnlink) return;
    if (state.sidebarSelection && state.sidebarSelection.type === 'project' && state.sidebarSelection.repoFullName === project.fullName) {
      state.sidebarSelection = { type: 'folder', folderId: GITHUB_FOLDER_ID };
    }
    toggleRepoAccess(project.fullName, false);
    renderApp();
  }

  async function deleteProject(repoFullName) {
    const project = (state.projects || []).find((p) => p && p.fullName === repoFullName);
    if (!project) return;

    const associatedCount = (state.tasks || []).filter((t) => t.repoFullName === project.fullName).length;
    const confirmed = await showConfirm({
      title: 'Delete Project',
      message: !project.isLocal
        ? `Delete "${project.name}" (${project.fullName}) and its ${associatedCount} local ${associatedCount === 1 ? 'task' : 'tasks'} from ProgList? Remote GitHub issues will not be deleted.`
        : (associatedCount > 0
          ? `Are you sure you want to delete "${project.name}" and its ${associatedCount} ${associatedCount === 1 ? 'task' : 'tasks'}? This cannot be undone.`
          : `Are you sure you want to delete "${project.name}"?`),
      confirmText: 'Delete Project',
      cancelText: 'Cancel',
      isDestructive: true,
      icon: 'danger'
    });
    if (!confirmed) return;

    state.tasks = (state.tasks || []).filter((t) => {
      if (t && t.repoFullName === project.fullName) {
        if (!state.deletedTaskIds.includes(t.id)) state.deletedTaskIds.push(t.id);
        return false;
      }
      return true;
    });

    if (!state.deletedRepoIds.includes(project.id)) {
      state.deletedRepoIds.push(project.id);
    }
    state.projects = (state.projects || []).filter((p) => p.id !== project.id);

    if (state.sidebarSelection && state.sidebarSelection.type === 'project' && state.sidebarSelection.repoFullName === project.fullName) {
      state.sidebarSelection = { type: 'folder', folderId: project.folderId || (project.isLocal ? LOCAL_FOLDER_ID : GITHUB_FOLDER_ID) };
    }

    saveLocalState();
    renderApp();
    triggerAutoSync();
    hapticFeedback();
    showToast(`Project "${project.name}" deleted`);
  }

  function createFolder(folderData) {
    const newFolder = {
      id: safeUUID(),
      name: folderData.name.trim(),
      iconName: folderData.iconName || 'folder',
      colorHex: folderData.colorHex || 'blue',
      isDefault: false,
      isGitHubFolder: false,
      sortOrder: state.folders.length,
      createdAt: new Date().toISOString()
    };

    state.folders.push(newFolder);
    state.expandedFolders[newFolder.id] = true;
    saveLocalState();
    renderApp();
    triggerAutoSync();
    showToast(`Folder "${newFolder.name}" created!`);
  }

  // --- Helper Queries ---
  function getProjectsForFolder(folder) {
    if (!folder) return [];
    if (folder.isDefault || folder.id === LOCAL_FOLDER_ID) {
      return state.projects.filter((p) => p.isLocal && (!p.folderId || p.folderId === LOCAL_FOLDER_ID));
    }
    if (folder.isGitHubFolder || folder.id === GITHUB_FOLDER_ID) {
      if (!hasConnectedGitHubAccount()) return [];
      return state.projects.filter((p) => !p.isLocal && p.isLinked);
    }
    return state.projects.filter((p) => p.folderId === folder.id && isGitHubRepoAccessible(p));
  }

  function getPendingCountForRepo(repoFullName) {
    if (!repoFullName) return 0;
    return state.tasks.filter((t) => t.repoFullName === repoFullName && !t.isTriage && (t.statusRaw === 'pending' || t.statusRaw === 'inProgress')).length;
  }

  function getTotalTasksForRepo(repoFullName) {
    if (!repoFullName) return 0;
    return state.tasks.filter((t) => t.repoFullName === repoFullName && !t.isTriage).length;
  }

  function getPendingCountForFolder(folder) {
    const projects = getProjectsForFolder(folder);
    const repoNames = new Set(projects.map((p) => p.fullName));
    return state.tasks.filter((t) => repoNames.has(t.repoFullName) && !t.isTriage && (t.statusRaw === 'pending' || t.statusRaw === 'inProgress')).length;
  }

  function getTriageTasks() {
    return (state.tasks || []).filter((t) => t.isTriage && t.statusRaw !== 'cancelled');
  }

  function getActiveOrFirstRepoName() {
    if (state.sidebarSelection && state.sidebarSelection.type === 'project') {
      if (isGitHubRepoAccessible(state.sidebarSelection.repoFullName)) {
        return state.sidebarSelection.repoFullName;
      }
    }
    const accessible = getAccessibleProjects();
    if (accessible.length > 0) {
      return accessible[0].fullName;
    }
    return 'local/Personal';
  }

  // --- AI Context Bridge ---
  function exportLLMContext(overrideRepoFullName = null) {
    let tasksToExport = state.tasks.filter((t) => t.statusRaw !== 'completed' && t.statusRaw !== 'cancelled' && t.llmExportable !== false);

    const scopedRepo = (typeof overrideRepoFullName === 'string' && overrideRepoFullName)
      ? overrideRepoFullName
      : (state.sidebarSelection && state.sidebarSelection.type === 'project' ? state.sidebarSelection.repoFullName : null);

    if (scopedRepo) {
      tasksToExport = tasksToExport.filter((t) => t.repoFullName === scopedRepo);
    }

    let md = `# ProgList - LLM Sprint Context\n`;
    md += `Export Date: ${new Date().toLocaleDateString('en-US')} ${new Date().toLocaleTimeString('en-US')}\n`;
    md += `Scope: ${scopedRepo || 'All Projects'}\n`;
    md += `Total active tasks: ${tasksToExport.length}\n\n`;

    if (tasksToExport.length === 0) {
      md += `No pending tasks.\n`;
    } else {
      tasksToExport.forEach((t) => {
        const cat = (CATEGORY_MAP[t.categoryRaw] || {}).label || t.categoryRaw;
        const prio = (PRIORITY_MAP[t.priorityRaw] || {}).label || t.priorityRaw;
        const stat = t.statusRaw === 'inProgress' ? 'In Progress' : 'Pending';
        const issueTag = t.gitHubIssueNumber ? ` (#${t.gitHubIssueNumber})` : '';
        md += `- [ ] [${cat}] **${t.title}**${issueTag}\n`;
        md += `  - Project: \`${t.repoFullName || 'Local'}\` | Priority: ${prio} | Status: ${stat}\n`;
        if (t.taskDetails) {
          md += `  - Description: ${t.taskDetails}\n`;
        }
        md += `\n`;
      });
    }

    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(md).then(() => {
        hapticFeedback();
        showToast('Context copied to clipboard for Claude/ChatGPT!');
      });
    } else {
      const textarea = document.createElement('textarea');
      textarea.value = md;
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand('copy');
      document.body.removeChild(textarea);
      showToast('Context copied!');
    }
  }

  // =====================================================================
  // PRIMARY VIEW RENDERERS (APPLE HIG macOS & iOS SPLIT VIEW)
  // =====================================================================

  function renderApp() {
    renderSidebar();
    renderDetailPane();
    updateAppBadges();
    updateLayoutResponsiveness();
  }

  function updateLayoutResponsiveness() {
    const layout = document.getElementById('pwa-split-layout');
    if (!layout) return;

    if (state.mobileNavLevel === 'sidebar') {
      layout.classList.add('mobile-sidebar-active');
      layout.classList.remove('mobile-detail-active');
    } else {
      layout.classList.add('mobile-detail-active');
      layout.classList.remove('mobile-sidebar-active');
    }
  }

  // --- Apple HIG Avatar Color System & Initials (UserAvatarView Parity) ---
  const AVATAR_COLORS = {
    blue: { bg: 'linear-gradient(135deg, #0071e3, #0056b3)', solid: '#0071e3', label: 'Blue' },
    purple: { bg: 'linear-gradient(135deg, #af52de, #8936b2)', solid: '#af52de', label: 'Purple' },
    cyan: { bg: 'linear-gradient(135deg, #32ade6, #0077b6)', solid: '#32ade6', label: 'Cyan' },
    orange: { bg: 'linear-gradient(135deg, #ff9500, #cc7700)', solid: '#ff9500', label: 'Orange' },
    green: { bg: 'linear-gradient(135deg, #34c759, #248a3d)', solid: '#34c759', label: 'Green' },
    pink: { bg: 'linear-gradient(135deg, #ff2d55, #c71f3d)', solid: '#ff2d55', label: 'Pink' }
  };

  function getUserInitials(name) {
    if (!name || !name.trim()) return 'PL';
    const parts = name.trim().split(/\s+/);
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name.trim().slice(0, 2).toUpperCase();
  }

  function renderSidebar() {
    // 1. Profile Header
    const card = document.getElementById('sidebar-profile-card');
    const avatar = document.getElementById('sidebar-user-avatar');
    const name = document.getElementById('sidebar-user-name');
    const handle = document.getElementById('sidebar-user-handle');

    const isAccountSelected = state.sidebarSelection && state.sidebarSelection.type === 'account';
    if (card) {
      card.classList.toggle('selected', !!isAccountSelected);
      card.classList.toggle('active', !!isAccountSelected);
    }

    const displayName = state.userProfile.fullName || (state.settings.userEmail ? state.settings.userEmail.split('@')[0] : 'User');
    const fallbackHandle = (state.settings.userEmail ? state.settings.userEmail.split('@')[0] : displayName).toLowerCase().replace(/[^a-z0-9_]/g, '') || 'user';
    const rawHandle = (state.userProfile.userHandle || '').replace(/^@/, '').trim() || fallbackHandle;
    const displayHandle = `@${rawHandle}`;
    const initials = getUserInitials(displayName);

    if (avatar) {
      const safeCustomAvatar = sanitizeAvatarDataUrl(state.userProfile.customAvatarData);
      if (safeCustomAvatar) {
        avatar.innerHTML = `<img src="${safeCustomAvatar}" alt="Avatar" style="width: 100%; height: 100%; border-radius: 50%; object-fit: cover;">`;
        avatar.style.background = 'transparent';
      } else {
        const colorGrad = (AVATAR_COLORS[state.userProfile.avatarColorHex] || AVATAR_COLORS.blue).bg;
        avatar.textContent = initials;
        avatar.style.background = colorGrad;
      }
    }
    if (name) name.textContent = displayName;
    if (handle) handle.textContent = displayHandle;

    // Workspace Navigation Selection State
    const selType = state.sidebarSelection ? state.sidebarSelection.type : null;
    document.getElementById('nav-item-triage')?.classList.toggle('active', selType === 'triage');
    document.getElementById('nav-item-insights')?.classList.toggle('active', selType === 'insights');
    document.getElementById('nav-item-all-tasks')?.classList.toggle('active', selType === 'allTasks');
    document.getElementById('nav-item-github-hub')?.classList.toggle('active', selType === 'githubHub');
    document.getElementById('nav-item-cycles')?.classList.toggle('active', selType === 'cycles');
    document.getElementById('nav-item-roadmaps')?.classList.toggle('active', selType === 'roadmaps');
    const roadmapsBadge = document.getElementById('sidebar-badge-roadmaps');
    if (roadmapsBadge) {
      roadmapsBadge.textContent = getAccessibleProjects().length;
    }
    updateAppBadges();

    // 2. Folders Tree
    const tree = document.getElementById('sidebar-folders-tree');
    if (!tree) return;

    const query = (state.filters.sidebarSearch || '').trim().toLowerCase();

    const githubIconSvg = `<svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>`;
    const folderIconSvg = `<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>`;

    tree.innerHTML = state.folders
      .map((folder) => {
        const isSelected = state.sidebarSelection && state.sidebarSelection.type === 'folder' && state.sidebarSelection.folderId === folder.id;
        const isExpanded = state.expandedFolders[folder.id] !== false;
        const projects = getProjectsForFolder(folder);
        const pendingCount = getPendingCountForFolder(folder);
        const isGitHub = folder.isGitHubFolder || folder.id === GITHUB_FOLDER_ID;

        // Filter projects by search
        const filteredProjects = projects.filter((p) => {
          if (!query) return true;
          return p.name.toLowerCase().includes(query) || (p.fullName && p.fullName.toLowerCase().includes(query));
        });

        // Folder badge (Zero emojis)
        let badgeHtml = '';
        if (isGitHub) {
          badgeHtml = `<span class="sidebar-badge">${projects.length}</span>`;
        } else if (pendingCount === 0) {
          badgeHtml = `<span class="sidebar-badge calm-zero">0</span>`;
        } else {
          badgeHtml = `<span class="sidebar-badge pending">${pendingCount}</span>`;
        }

        // Clean SVG icon (Zero emojis)
        const iconSvg = isGitHub ? githubIconSvg : folderIconSvg;

        // Subnav Projects List (Zero emojis)
        let subnavHtml = '';
        if (isExpanded && filteredProjects.length > 0) {
          subnavHtml = `
            <div class="sidebar-subnav">
              ${filteredProjects
                .map((p) => {
                  const isProjectSelected = state.sidebarSelection && state.sidebarSelection.type === 'project' && state.sidebarSelection.repoFullName === p.fullName;
                  const projectPending = getPendingCountForRepo(p.fullName);
                  const pBadge = p.openIssuesCount > 0 ? `<span class="apple-badge badge-purple" style="font-size: 11px; padding: 2px 7px;">#${p.openIssuesCount}</span>` : projectPending > 0 ? `<span class="sidebar-badge pending" style="font-size: 11px; padding: 2px 7px;">${projectPending}</span>` : '';
                  const itemIcon = p.isLocal
                    ? `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 17 10 11 4 5"></polyline><line x1="12" y1="19" x2="20" y2="19"></line></svg>`
                    : githubIconSvg;

                  // Sidebar Progress Ring (linear.app standard)
                  const projTasks = state.tasks.filter((t) => t.repoFullName === p.fullName);
                  const projTotal = projTasks.length;
                  const projCompleted = projTasks.filter((t) => t.statusRaw === 'completed').length;
                  const projPercent = projTotal > 0 ? Math.round((projCompleted / projTotal) * 100) : 0;
                  const ringRadius = 6;
                  const ringCircumference = 2 * Math.PI * ringRadius;
                  const ringOffset = ringCircumference - (ringCircumference * projPercent) / 100;
                  const ringSvg = `
                    <span class="sidebar-progress-ring" title="${projCompleted}/${projTotal} completed (${projPercent}%)">
                      <svg width="16" height="16" viewBox="0 0 16 16">
                        <circle class="ring-bg" cx="8" cy="8" r="${ringRadius}" fill="none" stroke-width="2" />
                        <circle class="ring-fill" cx="8" cy="8" r="${ringRadius}" fill="none" stroke-width="2" stroke="${projPercent === 100 ? 'var(--apple-green)' : 'var(--linear-accent)'}" stroke-dasharray="${ringCircumference}" stroke-dashoffset="${ringOffset}" stroke-linecap="round" />
                      </svg>
                    </span>
                  `;

                  return `
                    <div class="sidebar-subitem ${isProjectSelected ? 'active' : ''}" data-project-fullname="${escapeHtml(p.fullName)}">
                      <span class="sidebar-subitem-icon">${itemIcon}</span>
                      <span class="sidebar-item-label">${escapeHtml(p.name)}</span>
                      <div style="display: flex; align-items: center; gap: 6px; margin-left: auto;">
                        ${pBadge}
                        ${ringSvg}
                      </div>
                    </div>
                  `;
                })
                .join('')}
            </div>
          `;
        }

        return `
          <div class="sidebar-folder-group">
            <div class="sidebar-nav-item ${isSelected ? 'active' : ''}" data-folder-id="${folder.id}">
              <span class="sidebar-icon">${iconSvg}</span>
              <span class="sidebar-item-label">${escapeHtml(folder.name)}</span>
              ${badgeHtml}
              <button type="button" class="chevron-btn ${isExpanded ? 'expanded' : ''}" data-toggle-folder="${folder.id}" title="Toggle subprojects">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><polyline points="9 18 15 12 9 6"></polyline></svg>
              </button>
            </div>
            ${subnavHtml}
          </div>
        `;
      })
      .join('');

    // Attach Sidebar Click and Double-Click Listeners
    tree.querySelectorAll('.sidebar-nav-item').forEach((item) => {
      // Single click selects folder
      item.addEventListener('click', (e) => {
        if (e.target.closest('.chevron-btn')) return;
        const folderId = item.getAttribute('data-folder-id');
        selectFolder(folderId);
      });

      // Double click unfolds/folds folder
      item.addEventListener('dblclick', (e) => {
        e.stopPropagation();
        const folderId = item.getAttribute('data-folder-id');
        state.expandedFolders[folderId] = !state.expandedFolders[folderId];
        renderSidebar();
      });
    });

    tree.querySelectorAll('.chevron-btn').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const folderId = btn.getAttribute('data-toggle-folder');
        state.expandedFolders[folderId] = !state.expandedFolders[folderId];
        renderSidebar();
      });
    });

    tree.querySelectorAll('.sidebar-subitem').forEach((subitem) => {
      const fullName = subitem.getAttribute('data-project-fullname');
      subitem.addEventListener('click', (e) => {
        e.stopPropagation();
        const suppressUntil = parseInt(subitem.dataset.suppressNextClickUntil || '0', 10);
        if (Date.now() < suppressUntil) return;
        selectProject(fullName);
      });
      attachProjectContextTriggers(subitem, fullName);
    });
  }

  // --- iOS Spring Bounce & Elastic Overscroll Physics Engine ---
  function ensureSpringBounceEffect(container) {
    if (!container) return;
    let spacer = container.querySelector('.ios-spring-spacer');
    if (!spacer) {
      spacer = document.createElement('div');
      spacer.className = 'ios-spring-spacer';
      spacer.setAttribute('aria-hidden', 'true');
      container.appendChild(spacer);
    }
    spacer.style.height = '2px';
    requestAnimationFrame(() => {
      if (!container) return;
      const overflowGap = container.scrollHeight - container.clientHeight;
      if (overflowGap <= 0) {
        // Content fits on screen! Add just enough invisible height so scrollHeight > clientHeight + 4px.
        // This instructs WebKit's native touch engine to always enable rubber-band spring rebound!
        spacer.style.height = Math.max(4, Math.abs(overflowGap) + 4) + 'px';
      }
    });
  }

  function renderDetailPane() {
    const titleEl = document.getElementById('detail-header-title');
    const badgeEl = document.getElementById('detail-header-badge');
    const actionsEl = document.getElementById('detail-header-actions');
    const contentBody = document.getElementById('detail-content-body');
    const backBtn = document.getElementById('detail-back-btn');
    const backLabel = document.getElementById('detail-back-label');
    const sidebarToggleBtn = document.getElementById('sidebar-toggle-btn');
    const headerBar = document.querySelector('.detail-header-bar');

    if (!contentBody) return;

    const sel = state.sidebarSelection || { type: 'folder', folderId: LOCAL_FOLDER_ID };
    const isProject = sel.type === 'project';

    // Standardize navigation controls: sidebar toggle is always accessible
    if (sidebarToggleBtn) {
      sidebarToggleBtn.style.display = 'inline-flex';
    }

    // Back button is displayed conditionally ONLY when inside a project drilldown
    if (headerBar) {
      if (isProject) {
        headerBar.classList.add('has-back-btn');
      } else {
        headerBar.classList.remove('has-back-btn');
      }
    }
    if (backBtn) {
      backBtn.style.display = isProject ? 'inline-flex' : 'none';
    }

    // --- CASE 0: TRIAGE / INBOX VIEW (Linear Standard) ---
    if (sel.type === 'triage') {
      const triageTasks = getTriageTasks();
      if (titleEl) titleEl.textContent = 'Triage / Inbox';
      if (badgeEl) {
        if (triageTasks.length > 0) {
          badgeEl.textContent = `${triageTasks.length} pending`;
          badgeEl.className = 'apple-badge badge-orange';
          badgeEl.style.display = 'inline-flex';
        } else {
          badgeEl.style.display = 'none';
        }
      }

      if (actionsEl) {
        actionsEl.innerHTML = `
          <button type="button" class="cmd-k-trigger-btn" id="btn-triage-cmd-k" title="Command Palette (⌘K)">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            <span>Search</span>
            <kbd>⌘K</kbd>
          </button>
          <button type="button" class="apple-btn" id="btn-new-triage-task" title="New Triage Request">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>New Request</span>
          </button>
        `;
        document.getElementById('btn-triage-cmd-k')?.addEventListener('click', openCommandPalette);
        document.getElementById('btn-new-triage-task')?.addEventListener('click', () => {
          openNewTaskModal();
          const triageToggle = document.getElementById('new-task-is-triage');
          if (triageToggle) triageToggle.checked = true;
        });
      }

      contentBody.innerHTML = renderTriageContent();
      attachTriageListeners();
    }

    // --- CASE 1: FOLDER DETAIL VIEW ---
    else if (sel.type === 'folder') {
      const folder = state.folders.find((f) => f.id === sel.folderId) || state.folders[0];
      const projects = getProjectsForFolder(folder);
      const pendingCount = getPendingCountForFolder(folder);

      if (titleEl) titleEl.textContent = folder ? folder.name : 'Local';
      if (badgeEl) badgeEl.style.display = 'none'; // Blue badge removed

      if (actionsEl) {
        const isGhFolder = folder && (folder.isGitHubFolder || folder.id === GITHUB_FOLDER_ID);
        const canSyncGh = isGhFolder && hasConnectedGitHubAccount() && projects.length > 0;
        const anySpinning = canSyncGh && projects.some((p) => p.fullName && activeIssueSyncRepos.has(p.fullName.toLowerCase()));
        actionsEl.innerHTML = `
          ${canSyncGh ? `
            <button type="button" class="cmd-k-trigger-btn" id="btn-sync-all-gh-issues" title="Sync all GitHub Issues (Open, Closed, Not Planned)">
              <svg id="icon-sync-all-gh-issues" class="${anySpinning ? 'spinning' : ''}" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="23 4 23 10 17 10"></polyline><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"></path></svg>
              <span id="btn-sync-all-gh-issues-label">${anySpinning ? 'Syncing...' : 'Sync Issues'}</span>
            </button>
          ` : ''}
          <button type="button" class="apple-btn" id="btn-add-task" title="New Task (⌘N)">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>New Task</span>
          </button>
        `;
        document.getElementById('btn-sync-all-gh-issues')?.addEventListener('click', () => {
          syncAllLinkedGitHubIssues({ showToast: true, force: true });
        });
        document.getElementById('btn-add-task')?.addEventListener('click', openNewTaskModal);
      }

      contentBody.innerHTML = renderFolderDetailContent(folder, projects, pendingCount);
      attachFolderDetailListeners(folder);
    }

    // --- CASE 2: PROJECT TASK PANEL ---
    else if (sel.type === 'project') {
      const accessibleProjects = getAccessibleProjects();
      const project = accessibleProjects.find((p) => p.fullName === sel.repoFullName) || accessibleProjects[0];
      const parentFolder = state.folders.find((f) => f.id === project?.folderId) || state.folders[0];

      if (titleEl) titleEl.textContent = project ? project.name : 'Tasks';
      if (badgeEl) badgeEl.style.display = 'none'; // Blue badge removed per user request
      if (backBtn && backLabel) {
        backLabel.textContent = parentFolder ? parentFolder.name : 'Folders';
      }

      if (actionsEl) {
        const isGhRepo = project && !project.isLocal;
        const isRepoSyncing = !!(isGhRepo && project.fullName && activeIssueSyncRepos.has(project.fullName.toLowerCase()));
        actionsEl.innerHTML = `
          ${isGhRepo ? `
            <button type="button" class="cmd-k-trigger-btn" id="btn-sync-repo-issues" title="Sync GitHub Issues (Open, Closed, Not Planned)">
              <svg id="icon-sync-repo-issues" class="${isRepoSyncing ? 'spinning' : ''}" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="23 4 23 10 17 10"></polyline><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"></path></svg>
              <span class="hide-mobile" id="btn-sync-repo-issues-label">${isRepoSyncing ? 'Syncing...' : 'Sync Issues'}</span>
            </button>
          ` : ''}
          <div class="view-mode-toggle hide-mobile" role="group" aria-label="View mode">
            <button type="button" class="view-mode-btn ${state.taskViewMode === 'list' ? 'active' : ''}" id="btn-view-mode-list" title="List View (⌘1)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="8" y1="6" x2="21" y2="6"></line><line x1="8" y1="12" x2="21" y2="12"></line><line x1="8" y1="18" x2="21" y2="18"></line><line x1="3" y1="6" x2="3.01" y2="6"></line><line x1="3" y1="12" x2="3.01" y2="12"></line><line x1="3" y1="18" x2="3.01" y2="18"></line></svg>
            </button>
            <button type="button" class="view-mode-btn ${state.taskViewMode === 'board' ? 'active' : ''}" id="btn-view-mode-board" title="Board View (⌘2)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="7" height="18" rx="1"></rect><rect x="14" y="3" width="7" height="11" rx="1"></rect></svg>
            </button>
          </div>
          <button type="button" class="cmd-k-trigger-btn" id="btn-cmd-k-trigger" title="Command Palette (⌘K)">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            <span>Search</span>
            <kbd>⌘K</kbd>
          </button>
          <button type="button" class="apple-btn" id="btn-add-task" title="New Task (⌘N)">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>New Task</span>
          </button>
        `;
        document.getElementById('btn-sync-repo-issues')?.addEventListener('click', () => {
          if (project && !project.isLocal) {
            syncGitHubIssuesForRepo(project.fullName, { showToast: true, force: true });
          }
        });
        document.getElementById('btn-view-mode-list')?.addEventListener('click', () => setTaskViewMode('list'));
        document.getElementById('btn-view-mode-board')?.addEventListener('click', () => setTaskViewMode('board'));
        document.getElementById('btn-cmd-k-trigger')?.addEventListener('click', openCommandPalette);
        document.getElementById('btn-add-task')?.addEventListener('click', () => openNewTaskModal());
      }

      contentBody.innerHTML = renderProjectTasksContent(project);
      attachProjectTasksListeners(project);
    }

    // --- CASE 3: ALL TASKS VIEW ---
    else if (sel.type === 'allTasks') {
      if (titleEl) titleEl.textContent = 'All Tasks';
      if (badgeEl) badgeEl.style.display = 'none';

      if (actionsEl) {
        actionsEl.innerHTML = `
          <div class="view-mode-toggle hide-mobile" role="group" aria-label="View mode">
            <button type="button" class="view-mode-btn ${state.taskViewMode === 'list' ? 'active' : ''}" id="btn-all-view-mode-list" title="List View (⌘1)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="8" y1="6" x2="21" y2="6"></line><line x1="8" y1="12" x2="21" y2="12"></line><line x1="8" y1="18" x2="21" y2="18"></line><line x1="3" y1="6" x2="3.01" y2="6"></line><line x1="3" y1="12" x2="3.01" y2="12"></line><line x1="3" y1="18" x2="3.01" y2="18"></line></svg>
            </button>
            <button type="button" class="view-mode-btn ${state.taskViewMode === 'board' ? 'active' : ''}" id="btn-all-view-mode-board" title="Board View (⌘2)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="7" height="18" rx="1"></rect><rect x="14" y="3" width="7" height="11" rx="1"></rect></svg>
            </button>
          </div>
          <button type="button" class="cmd-k-trigger-btn" id="btn-all-cmd-k-trigger" title="Command Palette (⌘K)">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            <span>Search</span>
            <kbd>⌘K</kbd>
          </button>
          <button type="button" class="apple-btn" id="btn-add-task" title="New Task (⌘N)">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>New Task</span>
          </button>
        `;
        document.getElementById('btn-all-view-mode-list')?.addEventListener('click', () => setTaskViewMode('list'));
        document.getElementById('btn-all-view-mode-board')?.addEventListener('click', () => setTaskViewMode('board'));
        document.getElementById('btn-all-cmd-k-trigger')?.addEventListener('click', openCommandPalette);
        document.getElementById('btn-add-task')?.addEventListener('click', () => openNewTaskModal());
      }

      contentBody.innerHTML = renderAllTasksContent();
      attachAllTasksListeners();
    }

    // --- CASE 4: GITHUB HUB & AI VIEW ---
    else if (sel.type === 'githubHub') {
      if (titleEl) titleEl.textContent = 'GitHub Projects Hub & AI';
      if (badgeEl) badgeEl.style.display = 'none';

      if (actionsEl) {
        actionsEl.innerHTML = `
          <button type="button" class="apple-btn" id="btn-hub-export" title="Copy AI Context">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"></polygon></svg>
            <span>Copy Context</span>
          </button>
        `;
        document.getElementById('btn-hub-export')?.addEventListener('click', exportLLMContext);
      }

      contentBody.innerHTML = renderGitHubHubContent();
      attachGitHubHubListeners();
    }

    // --- CASE 5: ACCOUNT & PROFILE SETTINGS VIEW (AccountSettingsView Parity) ---
    else if (sel.type === 'account') {
      if (titleEl) titleEl.textContent = 'Account';
      if (badgeEl) badgeEl.style.display = 'none';

      if (actionsEl) {
        actionsEl.innerHTML = '';
      }

      contentBody.innerHTML = renderAccountSettingsContent();
      attachAccountSettingsListeners();
    }

    // --- CASE 6: INSIGHTS & ANALYTICS VIEW (LINEAR STYLE) ---
    else if (sel.type === 'insights') {
      if (titleEl) titleEl.textContent = 'Insights';
      if (badgeEl) {
        badgeEl.style.display = 'inline-flex';
        badgeEl.textContent = 'Linear Analytics';
        badgeEl.className = 'apple-badge badge-blue';
      }

      if (actionsEl) {
        const currentScope = (state.insights && state.insights.scope) || 'all';
        actionsEl.innerHTML = `
          <select class="filter-select linear-select" id="insights-scope-filter" aria-label="Scope" style="font-size: 12.5px; height: 32px; padding: 0 10px;">
            <option value="all" ${currentScope === 'all' ? 'selected' : ''}>All Projects</option>
            ${getAccessibleProjects().map((p) => `<option value="${escapeHtml(p.fullName)}" ${currentScope === p.fullName ? 'selected' : ''}>${escapeHtml(p.name)}</option>`).join('')}
          </select>
          <button type="button" class="apple-btn apple-btn-secondary" id="btn-export-insights-summary" title="Copy Insights Report" style="font-size: 12.5px; height: 32px; padding: 0 12px;">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path></svg>
            <span>Copy Report</span>
          </button>
          <button type="button" class="apple-btn" id="btn-insights-new-task" title="New Task (C)" style="font-size: 12.5px; height: 32px; padding: 0 12px;">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>New Task</span>
          </button>
        `;
        document.getElementById('insights-scope-filter')?.addEventListener('change', (e) => {
          if (!state.insights) state.insights = { scope: 'all', timeRange: '30d' };
          state.insights.scope = e.target.value;
          renderDetailPane();
        });
        document.getElementById('btn-export-insights-summary')?.addEventListener('click', copyInsightsReport);
        document.getElementById('btn-insights-new-task')?.addEventListener('click', () => openNewTaskModal());
      }

      contentBody.innerHTML = renderInsightsContent();
      attachInsightsListeners();
    }

    // --- CASE 7: ROADMAPS & TIMELINE VIEW (LINEAR STANDARD) ---
    else if (sel.type === 'roadmaps') {
      if (titleEl) titleEl.textContent = 'Roadmaps';
      if (badgeEl) {
        badgeEl.style.display = 'inline-flex';
        badgeEl.textContent = 'Timeline & Milestones';
        badgeEl.className = 'apple-badge badge-purple';
      }

      if (actionsEl) {
        actionsEl.innerHTML = `
          <button type="button" class="cmd-k-trigger-btn" id="btn-roadmaps-cmd-k-trigger" title="Command Palette (⌘K)">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            <span>Search</span>
            <kbd>⌘K</kbd>
          </button>
          <button type="button" class="apple-btn apple-btn-secondary" id="btn-roadmaps-header-milestone" title="Add Milestone">
            <svg width="12" height="12" viewBox="0 0 16 16"><polygon points="8,1 15,8 8,15 1,8" fill="currentColor"/></svg>
            <span>+ Milestone</span>
          </button>
          <button type="button" class="apple-btn" id="btn-roadmaps-header-new-project" title="New Project">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>New Project</span>
          </button>
        `;
        document.getElementById('btn-roadmaps-cmd-k-trigger')?.addEventListener('click', openCommandPalette);
        document.getElementById('btn-roadmaps-header-milestone')?.addEventListener('click', () => openRoadmapModal(null, true));
        document.getElementById('btn-roadmaps-header-new-project')?.addEventListener('click', openNewProjectModal);
      }

      contentBody.innerHTML = renderRoadmapsContent();
      attachRoadmapsListeners();
    }

    // --- CASE 8: CYCLES (2-WEEK SPRINTS) VIEW (LINEAR STANDARD) ---
    else if (sel.type === 'cycles') {
      const currentCycle = getCurrentCycle();
      const dateRangeText = currentCycle ? formatCycleDateRange(currentCycle.startDate, currentCycle.endDate) : '';

      if (titleEl) titleEl.textContent = 'Cycles';
      if (badgeEl) {
        if (currentCycle) {
          badgeEl.textContent = `${currentCycle.name}: ${dateRangeText}`;
          badgeEl.className = 'apple-badge badge-green';
          badgeEl.style.display = 'inline-flex';
        } else {
          badgeEl.style.display = 'none';
        }
      }

      if (actionsEl) {
        actionsEl.innerHTML = '';
      }

      contentBody.innerHTML = renderCyclesContent();
      attachCyclesListeners();
    }

    // Ensure elastic spring rubber-band bounce effect across all views
    ensureSpringBounceEffect(contentBody);
  }

  // =====================================================================
  // LINEAR TRIAGE & INBOX ENGINE (linear.app Standard)
  // =====================================================================

  function renderTriageContent() {
    const triageTasks = getTriageTasks();

    if (triageTasks.length === 0) {
      return `
        <div class="triage-zero-state">
          <div class="triage-zero-card apple-card">
            <div class="triage-zero-icon">
              <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="22 12 16 12 14 15 10 15 8 12 2 12"></polyline>
                <path d="M5.45 5.11L2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.45-6.89A2 2 0 0 0 16.76 4H7.24a2 2 0 0 0-1.79 1.11z"></path>
              </svg>
              <span class="triage-zero-check">
                <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">
                  <polyline points="20 6 9 17 4 12"></polyline>
                </svg>
              </span>
            </div>
            <h3 class="triage-zero-title">Inbox Zero</h3>
            <p class="triage-zero-subtitle">All incoming requests and external issues have been reviewed. No items waiting in triage queue.</p>
            <div class="triage-zero-actions">
              <button type="button" class="apple-btn" id="btn-triage-seed-demo">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"></path><polyline points="7 10 12 15 17 10"></polyline><line x1="12" y1="15" x2="12" y2="3"></line></svg>
                <span>Simulate Incoming Request</span>
              </button>
              <button type="button" class="apple-btn apple-btn-secondary" id="btn-triage-new-custom">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
                <span>Create Triage Item</span>
              </button>
            </div>
            <div class="triage-zero-kbd-hint">
              <span>Shortcuts: <kbd>E</kbd> Accept &bull; <kbd>X</kbd> Decline &bull; <kbd>C</kbd> Quick Task</span>
            </div>
          </div>
        </div>
      `;
    }

    let activeTask = triageTasks.find((t) => t.id === state.activeTriageTaskId);
    if (!activeTask) {
      activeTask = triageTasks[0];
      state.activeTriageTaskId = activeTask.id;
    }
    const activeIdx = triageTasks.findIndex((t) => t.id === activeTask.id);

    // Left Queue List
    const queueItemsHtml = triageTasks.map((t) => {
      const isActive = t.id === activeTask.id;
      const prioColor = (typeof PRIORITY_COLORS !== 'undefined' && PRIORITY_COLORS[t.priorityRaw]) || (PRIORITY_MAP[t.priorityRaw] || {}).color || 'var(--text-muted)';
      const prioName = (typeof PRIORITY_LABELS !== 'undefined' && PRIORITY_LABELS[t.priorityRaw]) || (PRIORITY_MAP[t.priorityRaw] || {}).label || 'Medium';
      const source = t.triageSource || 'Incoming Issue';
      const author = t.triageAuthor || 'Reporter';
      const relTime = formatRelativeTime(t.createdAt);

      return `
        <div class="triage-queue-item ${isActive ? 'active' : ''}" data-triage-id="${t.id}" role="button" tabindex="0">
          <div class="triage-queue-item-header">
            <span class="triage-queue-prio-dot" style="background: ${prioColor};" title="Priority: ${prioName}"></span>
            <span class="triage-queue-source">${escapeHtml(source)}</span>
            <span class="triage-queue-time">${relTime}</span>
          </div>
          <div class="triage-queue-title">${escapeHtml(t.title)}</div>
          <div class="triage-queue-footer">
            <span class="triage-queue-author">by ${escapeHtml(author)}</span>
            ${t.assignee ? `<span class="triage-queue-assignee">@${escapeHtml(t.assignee)}</span>` : ''}
          </div>
        </div>
      `;
    }).join('');

    // Target project options
    const accessibleProjects = getAccessibleProjects();
    const activeTargetProject = activeTask.targetRepoFullName || (isGitHubRepoAccessible(activeTask.repoFullName) ? activeTask.repoFullName : null) || (accessibleProjects[0] ? accessibleProjects[0].fullName : 'local/Personal');
    const projectOptionsHtml = accessibleProjects.map((p) => {
      const isSelected = p.fullName === activeTargetProject;
      return `<option value="${escapeHtml(p.fullName)}" ${isSelected ? 'selected' : ''}>${escapeHtml(p.name)} (${p.isLocal ? 'Local' : 'GitHub'})</option>`;
    }).join('');

    const prioColor = (typeof PRIORITY_COLORS !== 'undefined' && PRIORITY_COLORS[activeTask.priorityRaw]) || (PRIORITY_MAP[activeTask.priorityRaw] || {}).color || 'var(--accent-blue)';
    const catColor = (typeof CATEGORY_COLORS !== 'undefined' && CATEGORY_COLORS[activeTask.categoryRaw]) || (CATEGORY_MAP[activeTask.categoryRaw] || {}).color || 'var(--apple-purple)';
    const relTime = formatRelativeTime(activeTask.createdAt);

    return `
      <div class="triage-container">
        <!-- Summary & Keycaps Strip -->
        <div class="triage-summary-strip">
          <div class="triage-progress-info">
            <span class="triage-progress-count">Item <strong>${activeIdx + 1}</strong> of <strong>${triageTasks.length}</strong></span>
            <span class="triage-progress-sep">&bull;</span>
            <span class="triage-progress-status">Linear Triage Queue</span>
          </div>
          <div class="triage-kbd-shortcuts-bar">
            <span class="triage-kbd-chip"><kbd>E</kbd> Accept</span>
            <span class="triage-kbd-chip"><kbd>X</kbd> Decline</span>
            <span class="triage-kbd-chip"><kbd>&uarr;</kbd><kbd>&darr;</kbd> Select</span>
          </div>
        </div>

        <div class="triage-split-layout">
          <!-- 1. LEFT: Queue List -->
          <aside class="triage-queue-pane" aria-label="Incoming Requests Queue">
            <div class="triage-queue-header">
              <span>Incoming Queue</span>
              <span class="triage-queue-badge">${triageTasks.length}</span>
            </div>
            <div class="triage-queue-list">
              ${queueItemsHtml}
            </div>
          </aside>

          <!-- 2. RIGHT: Evaluation Workspace Card -->
          <main class="triage-evaluation-pane" aria-label="Evaluate Task">
            <div class="triage-card apple-card">
              
              <!-- PROMINENT IMMEDIATE ACTION DOCK (Linear Standard) -->
              <div class="triage-action-dock">
                <!-- 1. Accept Button -->
                <button type="button" class="apple-btn apple-btn-accept" id="triage-btn-accept" title="Accept & Transfer to Project (E)">
                  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="20 6 9 17 4 12"></polyline>
                  </svg>
                  <span>Accept into Project</span>
                  <kbd class="triage-action-kbd">E</kbd>
                </button>

                <!-- 2. Assign Button & Dropdown -->
                <div class="triage-assign-container">
                  <button type="button" class="apple-btn apple-btn-secondary" id="triage-btn-assign" title="Assign to team member">
                    <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                      <circle cx="12" cy="7" r="4"></circle>
                    </svg>
                    <span id="triage-assignee-text">${activeTask.assignee ? '@' + escapeHtml(activeTask.assignee) : 'Assign'}</span>
                    <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><polyline points="6 9 12 15 18 9"></polyline></svg>
                  </button>
                  <div class="triage-assign-dropdown" id="triage-assign-dropdown" style="display: none;">
                    <div class="triage-assign-option ${!activeTask.assignee ? 'selected' : ''}" data-assignee="">
                      <span class="triage-assign-icon">
                        <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"></circle><line x1="4.93" y1="4.93" x2="19.07" y2="19.07"></line></svg>
                      </span>
                      <span>Unassigned</span>
                    </div>
                    <div class="triage-assign-option ${activeTask.assignee === (state.userProfile?.userHandle || '@user').replace(/^@/, '') ? 'selected' : ''}" data-assignee="${escapeHtml((state.userProfile?.userHandle || '@user').replace(/^@/, ''))}">
                      <span class="triage-assign-avatar blue">${((state.userProfile?.fullName || 'U').charAt(0)).toUpperCase()}</span>
                      <span>@${escapeHtml((state.userProfile?.userHandle || '@user').replace(/^@/, ''))} (You)</span>
                    </div>
                    ${((state.gitHubAccounts || []).find((a) => a.isActive) || (state.gitHubAccounts && state.gitHubAccounts[0])) ? `
                      <div class="triage-assign-option ${activeTask.assignee === ((state.gitHubAccounts.find(a => a.isActive) || state.gitHubAccounts[0]).username) ? 'selected' : ''}" data-assignee="${escapeHtml((state.gitHubAccounts.find(a => a.isActive) || state.gitHubAccounts[0]).username)}">
                        <span class="triage-assign-avatar purple">${((state.gitHubAccounts.find(a => a.isActive) || state.gitHubAccounts[0]).username.charAt(0)).toUpperCase()}</span>
                        <span>@${escapeHtml((state.gitHubAccounts.find(a => a.isActive) || state.gitHubAccounts[0]).username)} (GitHub)</span>
                      </div>
                    ` : ''}
                  </div>
                </div>

                <!-- 3. Decline / Mark Duplicate Button -->
                <button type="button" class="apple-btn apple-btn-decline" id="triage-btn-decline" title="Decline or Mark as Duplicate (X)">
                  <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="18" y1="6" x2="6" y2="18"></line>
                    <line x1="6" y1="6" x2="18" y2="18"></line>
                  </svg>
                  <span>Decline / Duplicate</span>
                  <kbd class="triage-action-kbd">X</kbd>
                </button>
              </div>

              <!-- DESTINATION PROJECT SELECTOR -->
              <div class="triage-destination-strip">
                <span class="triage-dest-label">
                  <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>
                  <span>Move into Project:</span>
                </span>
                <select class="triage-dest-select" id="triage-dest-project">
                  ${projectOptionsHtml}
                </select>
              </div>

              <!-- TASK CONTENT & METADATA -->
              <div class="triage-task-detail-card">
                <div class="triage-meta-row">
                  <span class="triage-source-badge">
                    <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="22 12 16 12 14 15 10 15 8 12 2 12"></polyline><path d="M5.45 5.11L2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.45-6.89A2 2 0 0 0 16.76 4H7.24a2 2 0 0 0-1.79 1.11z"></path></svg>
                    <span>${escapeHtml(activeTask.triageSource || 'External Source')}</span>
                  </span>
                  <span class="triage-reporter-info">Reported by <strong>${escapeHtml(activeTask.triageAuthor || 'Reporter')}</strong> &bull; ${relTime}</span>
                  <div class="triage-pills-group">
                    <span class="apple-badge" style="color: ${prioColor}; background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); font-size: 11.5px;">
                      ${(typeof PRIORITY_LABELS !== 'undefined' && PRIORITY_LABELS[activeTask.priorityRaw]) || (PRIORITY_MAP[activeTask.priorityRaw] || {}).label || 'Medium'}
                    </span>
                    <span class="apple-badge" style="color: ${catColor}; background: rgba(255,255,255,0.05); border: 1px solid rgba(255,255,255,0.1); font-size: 11.5px;">
                      ${(typeof CATEGORY_LABELS !== 'undefined' && CATEGORY_LABELS[activeTask.categoryRaw]) || (CATEGORY_MAP[activeTask.categoryRaw] || {}).label || 'Feature'}
                    </span>
                  </div>
                </div>

                <h2 class="triage-task-title">${escapeHtml(activeTask.title)}</h2>

                <div class="triage-task-body markdown-body">
                  ${renderMarkdown(activeTask.taskDetails)}
                </div>
              </div>

            </div>
          </main>
        </div>
      </div>
    `;
  }

  function attachTriageListeners() {
    // 1. Queue Item click selection
    document.querySelectorAll('.triage-queue-item').forEach((item) => {
      item.addEventListener('click', () => {
        const id = item.getAttribute('data-triage-id');
        if (id && id !== state.activeTriageTaskId) {
          state.activeTriageTaskId = id;
          renderDetailPane();
        }
      });
    });

    // 2. Action: Accept (E)
    document.getElementById('triage-btn-accept')?.addEventListener('click', () => {
      if (state.activeTriageTaskId) {
        acceptTriageTask(state.activeTriageTaskId);
      }
    });

    // 3. Action: Decline (X)
    document.getElementById('triage-btn-decline')?.addEventListener('click', () => {
      if (state.activeTriageTaskId) {
        declineTriageTask(state.activeTriageTaskId);
      }
    });

    // 4. Action: Assign Popover
    const assignBtn = document.getElementById('triage-btn-assign');
    const assignDropdown = document.getElementById('triage-assign-dropdown');
    assignBtn?.addEventListener('click', (e) => {
      e.stopPropagation();
      if (assignDropdown) {
        const isShown = assignDropdown.style.display === 'block';
        assignDropdown.style.display = isShown ? 'none' : 'block';
      }
    });

    document.querySelectorAll('.triage-assign-option').forEach((opt) => {
      opt.addEventListener('click', (e) => {
        e.stopPropagation();
        const assignee = opt.getAttribute('data-assignee');
        if (state.activeTriageTaskId) {
          assignTriageTask(state.activeTriageTaskId, assignee);
        }
      });
    });

    // Close assign dropdown on outside click
    document.addEventListener('click', (e) => {
      if (assignDropdown && !e.target.closest('.triage-assign-container')) {
        assignDropdown.style.display = 'none';
      }
    });

    // 5. Destination Project change
    const destSelect = document.getElementById('triage-dest-project');
    destSelect?.addEventListener('change', (e) => {
      const task = state.tasks.find((t) => t.id === state.activeTriageTaskId);
      if (task) {
        task.targetRepoFullName = e.target.value;
        saveLocalState();
      }
    });

    // 6. Zero-state actions
    document.getElementById('btn-triage-seed-demo')?.addEventListener('click', () => {
      simulateIncomingTriageTask();
    });

    document.getElementById('btn-triage-new-custom')?.addEventListener('click', () => {
      openNewTaskModal();
      const triageToggle = document.getElementById('new-task-is-triage');
      if (triageToggle) triageToggle.checked = true;
    });
  }

  function acceptTriageTask(taskId, customProject) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    const accessible = getAccessibleProjects();
    const fallbackProject = (accessible[0] ? accessible[0].fullName : 'local/Personal');
    const candidateRepo = customProject || document.getElementById('triage-dest-project')?.value || task.targetRepoFullName || (isGitHubRepoAccessible(task.repoFullName) ? task.repoFullName : null);
    const targetProject = candidateRepo || fallbackProject;
    const projectObj = accessible.find((p) => p.fullName === targetProject);
    const projectName = projectObj ? projectObj.name : targetProject;

    task.isTriage = false;
    task.statusRaw = 'pending';
    task.repoFullName = targetProject;
    task.acceptedAt = new Date().toISOString();
    task.updatedAt = new Date().toISOString();

    // Auto-advance to next triage item
    const remaining = getTriageTasks();
    if (remaining.length > 0) {
      state.activeTriageTaskId = remaining[0].id;
    } else {
      state.activeTriageTaskId = null;
    }

    saveLocalState();
    renderApp();
    triggerAutoSync();
    hapticFeedback();
    showToast(`✓ Accepted into ${projectName} (E)`);
  }

  function declineTriageTask(taskId) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    task.isTriage = false;
    task.statusRaw = 'cancelled';
    task.declinedReason = 'duplicate';
    task.updatedAt = new Date().toISOString();

    // Auto-advance to next triage item
    const remaining = getTriageTasks();
    if (remaining.length > 0) {
      state.activeTriageTaskId = remaining[0].id;
    } else {
      state.activeTriageTaskId = null;
    }

    saveLocalState();
    renderApp();
    triggerAutoSync();
    hapticFeedback();
    showToast('✕ Declined / Marked as Duplicate (X)');
  }

  function assignTriageTask(taskId, assignee) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    task.assignee = assignee || null;
    task.updatedAt = new Date().toISOString();

    saveLocalState();
    renderDetailPane();
    triggerAutoSync();
    hapticFeedback();
    showToast(assignee ? `Assigned to @${assignee}` : 'Task unassigned');
  }

  function navigateTriage(direction) {
    const triageTasks = getTriageTasks();
    if (triageTasks.length === 0) return;

    let currentIdx = triageTasks.findIndex((t) => t.id === state.activeTriageTaskId);
    if (currentIdx === -1) currentIdx = 0;

    let nextIdx = currentIdx + direction;
    if (nextIdx < 0) nextIdx = triageTasks.length - 1;
    if (nextIdx >= triageTasks.length) nextIdx = 0;

    state.activeTriageTaskId = triageTasks[nextIdx].id;
    renderDetailPane();
  }

  function simulateIncomingTriageTask() {
    const samples = [
      {
        title: 'Customer Feedback: Support dark mode code block syntax highlighting',
        details: 'Multiple users noted that pre/code blocks in the drawer preview have low contrast against dark backgrounds.\n\n- [ ] Update inline code background opacity\n- [ ] Add copy button to code snippets\n- [ ] Test on iPhone Safari and macOS Chrome',
        category: 'feature',
        priority: 'high',
        source: 'Customer Portal',
        author: 'Elena Rostova'
      },
      {
        title: 'Bug Report: Rate-limit exponential backoff on GitHub API sync',
        details: 'Observed 403 secondary rate limit when polling 25+ repositories simultaneously on cold launch.\n\n```json\n{"status": 403, "error": "secondary_rate_limit"}\n```\n\nNeed to implement jittered exponential backoff: 3.5s -> 7s -> 14s.',
        category: 'bug',
        priority: 'urgent',
        source: 'Sentry Alert',
        author: 'System Monitor'
      },
      {
        title: 'Feature Request: Add Figma design link preview in drawer',
        details: 'Display embedded preview card when pasting Figma or GitHub URLs in the task notes editor.\n\n- [ ] Verify regex URL pattern\n- [ ] Render responsive iframe or metadata card',
        category: 'feature',
        priority: 'medium',
        source: 'Slack #feedback',
        author: 'Sarah Chen'
      }
    ];

    const sample = samples[Math.floor(Math.random() * samples.length)];
    const newTask = {
      id: safeUUID(),
      title: sample.title,
      taskDetails: sample.details,
      categoryRaw: sample.category,
      priorityRaw: sample.priority,
      statusRaw: 'pending',
      repoFullName: getActiveOrFirstRepoName(),
      gitHubIssueNumber: null,
      isTriage: true,
      triageSource: sample.source,
      triageAuthor: sample.author,
      assignee: null,
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      llmExportable: true
    };

    state.tasks.unshift(newTask);
    state.activeTriageTaskId = newTask.id;
    saveLocalState();
    renderApp();
    triggerAutoSync();
    hapticFeedback();
    showToast('📥 New incoming request added to Triage!');
  }

  // --- Folder Detail View Renderer ---
  function renderFolderDetailContent(folder, projects, pendingCount) {
    const isGitHub = folder && (folder.isGitHubFolder || folder.id === GITHUB_FOLDER_ID);

    // Filter projects by folder search query
    const query = (state.filters.folderSearch || '').trim().toLowerCase();
    let filtered = projects.filter((p) => {
      if (!query) return true;
      return p.name.toLowerCase().includes(query) || (p.fullName && p.fullName.toLowerCase().includes(query));
    });

    // Sort projects
    filtered.sort((a, b) => {
      if (state.filters.folderSort === 'name') {
        return a.name.localeCompare(b.name, 'en');
      }
      if (state.filters.folderSort === 'recent') {
        return new Date(b.updatedAt || 0) - new Date(a.updatedAt || 0);
      }
      return getPendingCountForRepo(b.fullName) - getPendingCountForRepo(a.fullName);
    });

    const githubIconSvg = `<svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>`;
    const terminalIconSvg = `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 17 10 11 4 5"></polyline><line x1="12" y1="19" x2="20" y2="19"></line></svg>`;

    const ghSyncErrors = isGitHub
      ? filtered
          .map((p) => ({ proj: p, st: repoIssueSyncStatus.get((p.fullName || '').toLowerCase()) }))
          .filter((entry) => entry.st && entry.st.state === 'error')
      : [];

    return `
      <!-- Controls Row: Search & Sort Filter -->
      <div class="app-controls-bar" style="margin-bottom: 0;">
        <div class="search-filter-row">
          <div class="search-bar-wrap">
            <span class="search-icon-wrap">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            </span>
            <input type="text" class="apple-input search-input-field" id="folder-search-input" placeholder="Search projects..." value="${escapeHtml(state.filters.folderSearch)}">
          </div>

          <select class="filter-select" id="folder-sort-select" aria-label="Sort projects">
            <option value="pending" ${state.filters.folderSort === 'pending' ? 'selected' : ''}>Most pending</option>
            <option value="recent" ${state.filters.folderSort === 'recent' ? 'selected' : ''}>Recently updated</option>
            <option value="name" ${state.filters.folderSort === 'name' ? 'selected' : ''}>Name (A-Z)</option>
          </select>
        </div>
      </div>

      ${ghSyncErrors.length > 0 ? `
        <div class="gh-sync-error-banner">
          <div class="gh-sync-error-text">
            <strong>Issue sync issue:</strong> ${escapeHtml(ghSyncErrors[0].st.errorMessage || 'Check GitHub permissions or OAuth token.')}
          </div>
          <div class="gh-sync-error-actions">
            <button type="button" class="apple-btn apple-btn-secondary" id="btn-folder-retry-gh-sync">Retry</button>
            <button type="button" class="apple-btn" id="btn-folder-reconnect-gh">Settings</button>
          </div>
        </div>
      ` : ''}

      <!-- Projects Grid -->
      <div class="projects-grid">
        ${filtered
          .map((project) => {
            const pending = getPendingCountForRepo(project.fullName);
            const total = getTotalTasksForRepo(project.fullName);
            const isGH = !project.isLocal;
            const normName = (project.fullName || '').toLowerCase();
            const isSyncingNow = isGH && activeIssueSyncRepos.has(normName);
            const syncMeta = isGH ? repoIssueSyncStatus.get(normName) : null;

            let pendingBadge = '';
            if (pending === 0) {
              pendingBadge = `<span class="apple-badge badge-neutral">0 pending</span>`;
            } else {
              pendingBadge = `<span class="apple-badge badge-orange">${pending} pending</span>`;
            }

            const projIcon = isGH ? githubIconSvg : terminalIconSvg;
            let footerStatus = 'Updated recently';
            if (isSyncingNow) {
              footerStatus = 'Syncing GitHub issues...';
            } else if (syncMeta && syncMeta.state === 'error') {
              footerStatus = `Sync error (${syncMeta.statusCode || 'network'})`;
            } else if (isGH && (project.lastIssueSyncAt || syncMeta?.syncedAt)) {
              footerStatus = `Issues synced ${formatRelativeTime(project.lastIssueSyncAt || syncMeta.syncedAt)}`;
            }

            return `
              <div class="project-card" data-project-click="${escapeHtml(project.fullName)}" tabindex="0" role="button">
                <div class="project-card-header">
                  <div>
                    <div class="project-card-title">${escapeHtml(project.name)}</div>
                    <span class="apple-subtitle" style="font-size: 11.5px;">${escapeHtml(project.fullName)}</span>
                  </div>
                  <span class="project-card-icon">${projIcon}</span>
                </div>

                <div class="project-card-badges">
                  ${pendingBadge}
                  <span class="apple-badge badge-blue">${total} ${total === 1 ? 'task' : 'tasks'}</span>
                  ${project.openIssuesCount > 0 ? `<span class="apple-badge badge-purple">#${project.openIssuesCount} open</span>` : ''}
                  ${project.closedIssuesCount > 0 ? `<span class="apple-badge badge-neutral">${project.closedIssuesCount} closed</span>` : ''}
                </div>

                <div class="project-card-footer">
                  <span class="apple-subtitle" style="font-size: 11px; ${syncMeta?.state === 'error' ? 'color: #ff6961;' : ''}">${escapeHtml(footerStatus)}</span>
                </div>
              </div>
            `;
          })
          .join('')}

        ${filtered.length === 0 && isGitHub ? `
          <div class="empty-state-box" style="grid-column: 1 / -1; padding: 36px 20px;">
            <div class="empty-state-icon">${githubIconSvg.replace('width="15" height="15"', 'width="28" height="28"')}</div>
            <h4 class="apple-title" style="font-size: 15px; margin: 0 0 4px 0;">${hasConnectedGitHubAccount() ? 'No GitHub repositories selected' : 'No GitHub account connected'}</h4>
            <p class="apple-subtitle" style="font-size: 13px; margin: 0 0 14px 0;">${hasConnectedGitHubAccount() ? 'Select repositories in Account settings to display them here.' : 'Connect your GitHub account in Account settings to sync repositories and issues.'}</p>
            ${!hasConnectedGitHubAccount() ? `
              <button type="button" class="apple-btn" id="btn-folder-connect-github" style="height: 34px; padding: 0 14px; font-size: 13px;">
                Connect GitHub Account
              </button>
            ` : `
              <button type="button" class="apple-btn apple-btn-secondary" id="btn-folder-manage-repos" style="height: 34px; padding: 0 14px; font-size: 13px;">
                Manage Repositories
              </button>
            `}
          </div>
        ` : ''}

        <!-- Add Project Card in Grid (Local folder only - GitHub repos are connected via Account) -->
        ${!isGitHub ? `
          <div class="project-card project-card-add" id="btn-grid-add-project" role="button" tabindex="0" title="Create new project in this folder">
            <div class="project-card-add-inner">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
              <span>New Project</span>
            </div>
          </div>
        ` : ''}
      </div>
    `;
  }
  function attachFolderDetailListeners(folder) {
    // Add project card click
    document.getElementById('btn-grid-add-project')?.addEventListener('click', openNewProjectModal);

    // Connect GitHub Account button -> opens Account -> GitHub tab
    document.getElementById('btn-folder-connect-github')?.addEventListener('click', () => {
      state.sidebarSelection = { type: 'account' };
      state.accountActiveTab = 'github';
      state.mobileNavLevel = 'detail';
      saveLocalState();
      renderApp();
    });

    // Folder retry / reconnect GitHub sync banner buttons
    document.getElementById('btn-folder-retry-gh-sync')?.addEventListener('click', () => {
      syncAllLinkedGitHubIssues({ showToast: true, force: true });
    });

    document.getElementById('btn-folder-reconnect-gh')?.addEventListener('click', () => {
      state.sidebarSelection = { type: 'account' };
      state.accountActiveTab = 'github';
      state.mobileNavLevel = 'detail';
      saveLocalState();
      renderApp();
    });

    // Manage GitHub Repos button
    document.getElementById('btn-folder-manage-repos')?.addEventListener('click', () => {
      openRepoAccessModal();
    });

    // Project card click -> drills down into project task panel (plus right-click / long-press context menu)
    document.querySelectorAll('[data-project-click]').forEach((card) => {
      const fullName = card.getAttribute('data-project-click');
      card.addEventListener('click', (e) => {
        const suppressUntil = parseInt(card.dataset.suppressNextClickUntil || '0', 10);
        if (Date.now() < suppressUntil) {
          e.preventDefault();
          e.stopPropagation();
          return;
        }
        selectProject(fullName);
      });
      attachProjectContextTriggers(card, fullName);
    });

    // Folder search input
    const searchInput = document.getElementById('folder-search-input');
    searchInput?.addEventListener('input', (e) => {
      state.filters.folderSearch = e.target.value;
      renderDetailPane();
    });

    // Folder sort select
    const sortSelect = document.getElementById('folder-sort-select');
    sortSelect?.addEventListener('change', (e) => {
      state.filters.folderSort = e.target.value;
      renderDetailPane();
    });
  }

  // --- Project Tasks View Renderer (ProjectTaskPanel Parity) ---
  function renderProjectTasksContent(project) {
    if (!project) return `<div class="empty-state-box">No project found.</div>`;

    const projectTasks = state.tasks.filter((t) => t.repoFullName === project.fullName);
    const pendingCount = projectTasks.filter((t) => t.statusRaw === 'pending').length;
    const inProgressCount = projectTasks.filter((t) => t.statusRaw === 'inProgress').length;
    const completedCount = projectTasks.filter((t) => t.statusRaw === 'completed').length;
    const overdueCount = projectTasks.filter(isTaskOverdue).length;
    const totalCount = projectTasks.length;
    const percent = totalCount > 0 ? Math.round((completedCount / totalCount) * 100) : 0;
    const isGhProj = !project.isLocal && project.fullName;
    const normRepo = isGhProj ? project.fullName.toLowerCase() : '';
    const isSyncingNow = isGhProj && activeIssueSyncRepos.has(normRepo);
    const repoSyncMeta = isGhProj ? repoIssueSyncStatus.get(normRepo) : null;

    return `
      <!-- Project Quick Stats Strip -->
      <div class="stats-summary-strip" style="margin-bottom: 0;">
        <div class="stats-metrics-row">
          <div class="stats-metrics-group">
            <span class="stat-metric-item"><span class="stat-metric-num">${totalCount}</span> ${totalCount === 1 ? 'task' : 'tasks'}</span>
            <span class="stats-separator">•</span>
            <span class="stat-metric-item"><span class="stat-metric-num">${pendingCount}</span> pending</span>
            <span class="stats-separator">•</span>
            <span class="stat-metric-item"><span class="stat-metric-num">${inProgressCount}</span> in progress</span>
            <span class="stats-separator">•</span>
            <span class="stat-metric-item"><span class="stat-metric-num">${completedCount}</span> completed</span>
            ${isSyncingNow ? `<span class="stats-separator">•</span><span class="stat-metric-item" style="color: var(--accent-blue);">Syncing issues...</span>` : ''}
          </div>
          <div class="stats-progress-label">
            <span class="stat-percent-num">${percent}%</span>
          </div>
        </div>

        <div class="progress-bar-track">
          <div class="progress-bar-fill ${percent === 100 ? 'is-complete' : ''}" style="width: ${percent}%;"></div>
        </div>
      </div>

      ${repoSyncMeta && repoSyncMeta.state === 'error' ? `
        <div class="gh-sync-error-banner">
          <div class="gh-sync-error-text">
            <strong>GitHub Issue Sync Error:</strong> ${escapeHtml(repoSyncMeta.errorMessage || 'Check GitHub OAuth permissions.')}
          </div>
          <div class="gh-sync-error-actions">
            <button type="button" class="apple-btn apple-btn-secondary" id="btn-retry-repo-issue-sync">Retry</button>
            <button type="button" class="apple-btn" id="btn-open-gh-settings-from-banner">Settings</button>
          </div>
        </div>
      ` : ''}

      <!-- Controls Bar: Task Search, Category & Linear View Switcher -->
      <div class="app-controls-bar" style="margin-bottom: 0;">
        <div class="search-filter-row">
          <div class="search-bar-wrap">
            <span class="search-icon-wrap">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            </span>
            <input type="text" class="apple-input search-input-field" id="project-task-search-input" placeholder="Search tasks in this project... (⌘F)" value="${escapeHtml(state.filters.search)}">
            <button type="button" class="search-clear-btn" id="project-task-search-clear" style="${state.filters.search ? 'display: block;' : 'display: none;'}">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2C6.47 2 2 6.47 2 12s4.47 10 10 10 10-4.47 10-10S17.53 2 12 2zm5 13.59L15.59 17 12 13.41 8.41 17 7 15.59 10.59 12 7 8.41 8.41 7 12 10.59 15.59 7 17 8.41 13.41 12 17 15.59z"/></svg>
            </button>
          </div>

          <select class="filter-select" id="project-category-filter-select" aria-label="Category">
            <option value="all" ${state.filters.category === 'all' ? 'selected' : ''}>All Categories</option>
            <option value="feature" ${state.filters.category === 'feature' ? 'selected' : ''}>Feature</option>
            <option value="fix" ${state.filters.category === 'fix' ? 'selected' : ''}>Fix</option>
            <option value="bug" ${state.filters.category === 'bug' ? 'selected' : ''}>Bug</option>
            <option value="note" ${state.filters.category === 'note' ? 'selected' : ''}>Note</option>
          </select>

          <!-- Linear View Switcher: List vs Board -->
          <div class="segmented-control view-mode-switcher" id="project-view-mode-switcher" role="tablist" aria-label="View Switcher">
            <button type="button" class="view-switch-btn ${state.taskViewMode === 'list' ? 'active' : ''}" data-view-mode="list" role="tab" aria-selected="${state.taskViewMode === 'list'}" title="List View (⌘1)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="8" y1="6" x2="21" y2="6"></line>
                <line x1="8" y1="12" x2="21" y2="12"></line>
                <line x1="8" y1="18" x2="21" y2="18"></line>
                <line x1="3" y1="6" x2="3.01" y2="6"></line>
                <line x1="3" y1="12" x2="3.01" y2="12"></line>
                <line x1="3" y1="18" x2="3.01" y2="18"></line>
              </svg>
              <span>List</span>
            </button>
            <button type="button" class="view-switch-btn ${state.taskViewMode === 'board' ? 'active' : ''}" data-view-mode="board" role="tab" aria-selected="${state.taskViewMode === 'board'}" title="Board View (⌘2)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="3" width="5" height="18" rx="1"></rect>
                <rect x="10" y="3" width="5" height="12" rx="1"></rect>
                <rect x="17" y="3" width="5" height="15" rx="1"></rect>
              </svg>
              <span>Board</span>
            </button>
          </div>
        </div>

        ${state.taskViewMode === 'list' ? `
        <!-- Quick Status Filter Chips (List View Only) -->
        <div class="status-chips-row">
          <button type="button" class="filter-chip ${state.filters.status === 'all' ? 'active' : ''}" data-project-status="all">All</button>
          <button type="button" class="filter-chip ${state.filters.status === 'pending' ? 'active' : ''}" data-project-status="pending">
            <span class="filter-dot pending"></span>
            <span>Pending</span>
          </button>
          <button type="button" class="filter-chip ${state.filters.status === 'inProgress' ? 'active' : ''}" data-project-status="inProgress">
            <span class="filter-dot inProgress"></span>
            <span>In Progress</span>
          </button>
          <button type="button" class="filter-chip ${state.filters.status === 'completed' ? 'active' : ''}" data-project-status="completed">
            <span class="filter-dot completed"></span>
            <span>Completed</span>
          </button>
          <button type="button" class="filter-chip ${state.filters.status === 'overdue' ? 'active overdue' : ''}" data-project-status="overdue">
            <span class="filter-dot overdue"></span>
            <span>Overdue</span>
            ${overdueCount > 0 ? `<span class="overdue-chip-count">${overdueCount}</span>` : ''}
          </button>
        </div>
        ` : ''}
      </div>

      ${state.taskViewMode === 'board' ? `
      <!-- Linear Kanban Board View -->
      <div class="kanban-board-container" id="kanban-board-container">
        ${renderKanbanBoard(project.fullName)}
      </div>
      ` : `
      <!-- Scoped Tasks Container (List View) -->
      <div class="tasks-container" id="tasks-container">
        ${renderFilteredTaskList(project.fullName)}
      </div>
      `}
    `;
  }

  function attachProjectTasksListeners(project) {
    document.getElementById('btn-retry-repo-issue-sync')?.addEventListener('click', () => {
      if (project && !project.isLocal) {
        syncGitHubIssuesForRepo(project.fullName, { showToast: true, force: true });
      }
    });

    document.getElementById('btn-open-gh-settings-from-banner')?.addEventListener('click', () => {
      state.sidebarSelection = { type: 'account' };
      state.accountActiveTab = 'github';
      state.mobileNavLevel = 'detail';
      saveLocalState();
      renderApp();
    });

    const searchInput = document.getElementById('project-task-search-input');
    const clearBtn = document.getElementById('project-task-search-clear');

    searchInput?.addEventListener('input', (e) => {
      state.filters.search = e.target.value;
      if (clearBtn) clearBtn.style.display = e.target.value ? 'block' : 'none';
      if (state.taskViewMode === 'board') {
        const boardEl = document.getElementById('kanban-board-container');
        if (boardEl) {
          boardEl.innerHTML = renderKanbanBoard(project?.fullName);
          attachKanbanEventListeners(project?.fullName);
        } else {
          renderDetailPane();
        }
      } else {
        const listEl = document.getElementById('tasks-container');
        if (listEl) {
          listEl.innerHTML = renderFilteredTaskList(project?.fullName);
          attachTaskCardEventListeners();
        } else {
          renderDetailPane();
        }
      }
    });

    clearBtn?.addEventListener('click', () => {
      if (searchInput) searchInput.value = '';
      state.filters.search = '';
      clearBtn.style.display = 'none';
      renderDetailPane();
      searchInput?.focus();
    });

    document.getElementById('project-category-filter-select')?.addEventListener('change', (e) => {
      state.filters.category = e.target.value;
      renderDetailPane();
    });

    document.querySelectorAll('#project-view-mode-switcher .view-switch-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const mode = btn.getAttribute('data-view-mode');
        if (mode) setTaskViewMode(mode);
      });
    });

    if (state.taskViewMode === 'list') {
      document.querySelectorAll('[data-project-status]').forEach((btn) => {
        btn.addEventListener('click', () => {
          state.filters.status = btn.getAttribute('data-project-status');
          renderDetailPane();
        });
      });
      attachTaskCardEventListeners();
    } else {
      attachKanbanEventListeners(project?.fullName);
    }
  }

  // --- All Tasks View Renderer (TaskListView Parity) ---
  function renderAllTasksContent() {
    const visibleTasks = state.tasks.filter((t) => !t.isTriage && isTaskVisibleForActiveAccounts(t));
    const totalCount = visibleTasks.length;
    const pendingCount = visibleTasks.filter((t) => t.statusRaw === 'pending').length;
    const inProgressCount = visibleTasks.filter((t) => t.statusRaw === 'inProgress').length;
    const completedCount = visibleTasks.filter((t) => t.statusRaw === 'completed').length;
    const overdueCount = visibleTasks.filter(isTaskOverdue).length;
    const percent = totalCount > 0 ? Math.round((completedCount / totalCount) * 100) : 0;

    return `
      <!-- Global Stats Summary Strip -->
      <div class="stats-summary-strip" style="margin-bottom: 0;">
        <div class="stats-metrics-row">
          <div class="stats-metrics-group">
            <span class="stat-metric-item"><span class="stat-metric-num">${totalCount}</span> ${totalCount === 1 ? 'task' : 'tasks'}</span>
            <span class="stats-separator">•</span>
            <span class="stat-metric-item"><span class="stat-metric-num">${pendingCount}</span> pending</span>
            <span class="stats-separator">•</span>
            <span class="stat-metric-item"><span class="stat-metric-num">${inProgressCount}</span> in progress</span>
            <span class="stats-separator">•</span>
            <span class="stat-metric-item"><span class="stat-metric-num">${completedCount}</span> completed</span>
          </div>
          <div class="stats-progress-label">
            <span class="stat-percent-num">${percent}%</span>
          </div>
        </div>

        <div class="progress-bar-track">
          <div class="progress-bar-fill ${percent === 100 ? 'is-complete' : ''}" style="width: ${percent}%;"></div>
        </div>
      </div>

      <!-- Controls Row: Search, Project Dropdown, Category Dropdown & Linear View Switcher -->
      <div class="app-controls-bar" style="margin-bottom: 0;">
        <div class="search-filter-row">
          <div class="search-bar-wrap">
            <span class="search-icon-wrap">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
            </span>
            <input type="text" class="apple-input search-input-field" id="all-task-search-input" placeholder="Search all tasks... (⌘F)" value="${escapeHtml(state.filters.search)}">
          </div>

          <select class="filter-select" id="all-task-project-filter" aria-label="Project">
            <option value="all" ${state.filters.project === 'all' ? 'selected' : ''}>All Projects</option>
            ${getAccessibleProjects()
              .map((p) => `<option value="${escapeHtml(p.fullName)}" ${state.filters.project === p.fullName ? 'selected' : ''}>${escapeHtml(p.name)}</option>`)
              .join('')}
          </select>

          <select class="filter-select" id="all-task-category-filter" aria-label="Category">
            <option value="all" ${state.filters.category === 'all' ? 'selected' : ''}>All Categories</option>
            <option value="feature" ${state.filters.category === 'feature' ? 'selected' : ''}>Feature</option>
            <option value="fix" ${state.filters.category === 'fix' ? 'selected' : ''}>Fix</option>
            <option value="bug" ${state.filters.category === 'bug' ? 'selected' : ''}>Bug</option>
            <option value="note" ${state.filters.category === 'note' ? 'selected' : ''}>Note</option>
          </select>

          <!-- Linear View Switcher: List vs Board -->
          <div class="segmented-control view-mode-switcher" id="all-tasks-view-mode-switcher" role="tablist" aria-label="View Switcher">
            <button type="button" class="view-switch-btn ${state.taskViewMode === 'list' ? 'active' : ''}" data-view-mode="list" role="tab" aria-selected="${state.taskViewMode === 'list'}" title="List View (⌘1)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="8" y1="6" x2="21" y2="6"></line>
                <line x1="8" y1="12" x2="21" y2="12"></line>
                <line x1="8" y1="18" x2="21" y2="18"></line>
                <line x1="3" y1="6" x2="3.01" y2="6"></line>
                <line x1="3" y1="12" x2="3.01" y2="12"></line>
                <line x1="3" y1="18" x2="3.01" y2="18"></line>
              </svg>
              <span>List</span>
            </button>
            <button type="button" class="view-switch-btn ${state.taskViewMode === 'board' ? 'active' : ''}" data-view-mode="board" role="tab" aria-selected="${state.taskViewMode === 'board'}" title="Board View (⌘2)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="3" width="5" height="18" rx="1"></rect>
                <rect x="10" y="3" width="5" height="12" rx="1"></rect>
                <rect x="17" y="3" width="5" height="15" rx="1"></rect>
              </svg>
              <span>Board</span>
            </button>
          </div>
        </div>

        ${state.taskViewMode === 'list' ? `
        <!-- Quick Status Filter Chips (List View Only) -->
        <div class="status-chips-row">
          <button type="button" class="filter-chip ${state.filters.status === 'all' ? 'active' : ''}" data-all-status="all">All</button>
          <button type="button" class="filter-chip ${state.filters.status === 'pending' ? 'active' : ''}" data-all-status="pending">
            <span class="filter-dot pending"></span>
            <span>Pending</span>
          </button>
          <button type="button" class="filter-chip ${state.filters.status === 'inProgress' ? 'active' : ''}" data-all-status="inProgress">
            <span class="filter-dot inProgress"></span>
            <span>In Progress</span>
          </button>
          <button type="button" class="filter-chip ${state.filters.status === 'completed' ? 'active' : ''}" data-all-status="completed">
            <span class="filter-dot completed"></span>
            <span>Completed</span>
          </button>
          <button type="button" class="filter-chip ${state.filters.status === 'overdue' ? 'active overdue' : ''}" data-all-status="overdue">
            <span class="filter-dot overdue"></span>
            <span>Overdue</span>
            ${overdueCount > 0 ? `<span class="overdue-chip-count">${overdueCount}</span>` : ''}
          </button>
        </div>
        ` : ''}
      </div>

      ${state.taskViewMode === 'board' ? `
      <!-- Linear Kanban Board View -->
      <div class="kanban-board-container" id="kanban-board-container">
        ${renderKanbanBoard(state.filters.project !== 'all' ? state.filters.project : null)}
      </div>
      ` : `
      <!-- Unified Tasks Container (List View) -->
      <div class="tasks-container" id="tasks-container">
        ${renderFilteredTaskList(null)}
      </div>
      `}
    `;
  }

  function attachAllTasksListeners() {
    document.getElementById('all-task-search-input')?.addEventListener('input', (e) => {
      state.filters.search = e.target.value;
      if (state.taskViewMode === 'board') {
        const boardEl = document.getElementById('kanban-board-container');
        if (boardEl) {
          boardEl.innerHTML = renderKanbanBoard(state.filters.project !== 'all' ? state.filters.project : null);
          attachKanbanEventListeners(state.filters.project !== 'all' ? state.filters.project : null);
        } else {
          renderDetailPane();
        }
      } else {
        const listEl = document.getElementById('tasks-container');
        if (listEl) {
          listEl.innerHTML = renderFilteredTaskList(null);
          attachTaskCardEventListeners();
        } else {
          renderDetailPane();
        }
      }
    });

    document.getElementById('all-task-project-filter')?.addEventListener('change', (e) => {
      state.filters.project = e.target.value;
      renderDetailPane();
    });

    document.getElementById('all-task-category-filter')?.addEventListener('change', (e) => {
      state.filters.category = e.target.value;
      renderDetailPane();
    });

    document.querySelectorAll('#all-tasks-view-mode-switcher .view-switch-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const mode = btn.getAttribute('data-view-mode');
        if (mode) setTaskViewMode(mode);
      });
    });

    if (state.taskViewMode === 'list') {
      document.querySelectorAll('[data-all-status]').forEach((btn) => {
        btn.addEventListener('click', () => {
          state.filters.status = btn.getAttribute('data-all-status');
          renderDetailPane();
        });
      });
      attachTaskCardEventListeners();
    } else {
      attachKanbanEventListeners(state.filters.project !== 'all' ? state.filters.project : null);
    }
  }

  // --- GitHub Hub & AI Panel View Renderer (GitHubProjectsPanelView Parity) ---
  // --- GitHub Hub & AI Panel View Renderer (GitHubProjectsPanelView Parity) ---
  function renderGitHubHubContent() {
    const linkedRepos = hasConnectedGitHubAccount()
      ? state.projects.filter((p) => !p.isLocal && p.isLinked)
      : [];
    const connectedAccount = (state.gitHubAccounts || [])[0];

    // Generate sample preview of what LLM context looks like
    const activeTasks = (state.tasks || []).filter((t) => t.statusRaw !== 'completed' && t.statusRaw !== 'cancelled' && t.llmExportable !== false).slice(0, 3);
    let samplePrompt = `# ProgList - LLM Project & Task Context\n`;
    samplePrompt += `Project Scope: ${linkedRepos.length > 0 ? linkedRepos.map(r => r.name).join(', ') : 'All Projects'}\n`;
    samplePrompt += `Active Tasks to Implement (${activeTasks.length}):\n`;
    if (activeTasks.length === 0) {
      samplePrompt += `- [ ] [Feature] Example Task (PERS-101): Implement biometric auth fallback\n`;
      samplePrompt += `  - Priority: High | Status: In Progress | Branch: feat/pers-101\n`;
    } else {
      activeTasks.forEach((t) => {
        const cat = (CATEGORY_MAP[t.categoryRaw] || {}).label || t.categoryRaw;
        const prio = (PRIORITY_MAP[t.priorityRaw] || {}).label || t.priorityRaw;
        samplePrompt += `- [ ] [${cat}] ${t.title} (${t.repoFullName || 'Local'})\n`;
        samplePrompt += `  - Priority: ${prio} | Status: ${t.statusRaw === 'inProgress' ? 'In Progress' : 'Pending'}\n`;
      });
    }

    return `
      <div style="display: flex; flex-direction: column; gap: 20px;">
        <!-- 1. Architectural Workflow Guide (3 Simple Steps) -->
        <div class="apple-card" style="padding: 20px; display: flex; flex-direction: column; gap: 14px;">
          <div style="display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 8px;">
            <div>
              <h3 class="apple-title" style="font-size: 16px; margin: 0 0 4px 0;">Πώς Λειτουργεί το GitHub & AI Context Hub</h3>
              <p class="apple-subtitle" style="font-size: 13px; margin: 0;">Σύνδεση αποθετηρίων, αμφίδρομος συγχρονισμός issues και άμεση εξαγωγή structured prompt για Claude & ChatGPT.</p>
            </div>
            <span class="apple-badge badge-blue">Developer Workflow</span>
          </div>

          <div class="hub-workflow-grid">
            <div class="hub-step-card">
              <div class="hub-step-title">
                <span class="hub-step-number">1</span>
                <span>Σύνδεση Repositories</span>
              </div>
              <p class="hub-step-desc">Συνδέετε το GitHub account σας. Το ProgList ανακαλύπτει τα repositories σας και επιλέγετε ποια θέλετε να παρακολουθείτε.</p>
            </div>

            <div class="hub-step-card">
              <div class="hub-step-title">
                <span class="hub-step-number">2</span>
                <span>Αμφίδρομος Συγχρονισμός</span>
              </div>
              <p class="hub-step-desc">Τα GitHub Issues μετατρέπονται σε διαδραστικά tasks. Όταν αλλάζετε κατάσταση (Completed), ενημερώνεται αυτόματα το GitHub.</p>
            </div>

            <div class="hub-step-card">
              <div class="hub-step-title">
                <span class="hub-step-number">3</span>
                <span>AI Prompt Context Export</span>
              </div>
              <p class="hub-step-desc">Με 1 κλικ, όλες οι εκκρεμότητες και οι περιγραφές μετατρέπονται σε δομημένο Markdown prompt έτοιμο για Claude / ChatGPT / Cursor.</p>
            </div>
          </div>
        </div>

        <!-- 2. Connection Status & Linked Repositories -->
        <div class="apple-card" style="padding: 20px; display: flex; flex-direction: column; gap: 14px;">
          <div style="display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 10px;">
            <div>
              <h3 class="apple-title" style="font-size: 15px; margin: 0 0 4px 0;">Συνδεδεμένα GitHub Repositories (${linkedRepos.length})</h3>
              <p class="apple-subtitle" style="font-size: 12.5px; margin: 0;">
                ${connectedAccount ? `Συνδεδεμένος λογαριασμός: <strong>@${escapeHtml(connectedAccount.username || connectedAccount.id || 'GitHub User')}</strong>` : 'Δεν υπάρχει συνδεδεμένος λογαριασμός GitHub.'}
              </p>
            </div>
            <div style="display: flex; align-items: center; gap: 8px;">
              ${hasConnectedGitHubAccount() ? `
                <button type="button" class="apple-btn apple-btn-secondary" id="btn-hub-sync-issues" style="height: 32px; padding: 0 12px; font-size: 12.5px; gap: 5px;">
                  <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="23 4 23 10 17 10"></polyline><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"></path></svg>
                  <span>Συγχρονισμός Issues</span>
                </button>
              ` : ''}
              <button type="button" class="apple-btn" id="btn-hub-manage-accounts" style="height: 32px; padding: 0 12px; font-size: 12.5px;">
                ${hasConnectedGitHubAccount() ? 'Διαχείριση Λογαριασμών & Repos' : 'Σύνδεση GitHub Λογαριασμού'}
              </button>
            </div>
          </div>

          <div style="display: flex; flex-direction: column; gap: 8px;">
            ${linkedRepos.length > 0
              ? linkedRepos
                  .map((repo) => {
                    return `
                      <div style="display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; background: var(--bg-control); border-radius: var(--radius-sm); border: 1px solid var(--border-subtle);">
                        <div style="display: flex; align-items: center; gap: 10px;">
                          <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>
                          <div>
                            <div style="font-size: 14px; font-weight: 600;">${escapeHtml(repo.name)}</div>
                            <div style="font-size: 11.5px; color: var(--text-muted);">${escapeHtml(repo.fullName)}</div>
                          </div>
                        </div>
                        <span class="apple-badge badge-green">✓ Συνδεδεμένο & Έτοιμο</span>
                      </div>
                    `;
                  })
                  .join('')
              : `
                <div style="display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 12px 0; flex-wrap: wrap;">
                  <span class="apple-subtitle">${hasConnectedGitHubAccount() ? 'Δεν έχετε επιλέξει repositories ακόμα. Μεταβείτε στη διαχείριση για να τσεκάρετε όσα θέλετε.' : 'Δεν έχει συνδεθεί λογαριασμός GitHub. Συνδέστε έναν λογαριασμό για αυτόματο συγχρονισμό repos & issues.'}</span>
                </div>
              `}
          </div>
        </div>

        <!-- 3. Live AI Context Generator & Export Tool -->
        <div class="apple-card" style="padding: 20px; display: flex; flex-direction: column; gap: 14px;">
          <div style="display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 10px;">
            <div>
              <h3 class="apple-title" style="font-size: 15px; margin: 0 0 4px 0;">AI Prompt Context Bridge (Claude & ChatGPT)</h3>
              <p class="apple-subtitle" style="font-size: 12.5px; margin: 0;">Δημιουργεί δομημένο κείμενο με όλες τις ανοιχτές εργασίες και οδηγίες Git, έτοιμο για επικόλληση σε AI βοηθούς.</p>
            </div>
            <button type="button" class="apple-btn" id="btn-copy-ai-context-hub" style="height: 34px; padding: 0 14px; gap: 6px;">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="14" height="14" x="8" y="8" rx="2" ry="2"></rect><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"></path></svg>
              <span>Αντιγραφή AI Prompt στο Πρόχειρο</span>
            </button>
          </div>

          <div class="ai-prompt-preview-container">
            <span style="font-size: 11px; text-transform: uppercase; letter-spacing: 0.05em; color: var(--text-muted); font-weight: 600;">Προεπισκόπηση Δομημένου Prompt:</span>
            <div class="ai-prompt-preview-box">${escapeHtml(samplePrompt)}</div>
            <span style="font-size: 11.5px; color: var(--text-muted);">
              💡 <em>Οδηγία: Πατήστε «Αντιγραφή AI Prompt» και κάντε επικόλληση (paste) στο Claude, ChatGPT ή Cursor με το ερώτημα: «Εδώ είναι οι τρέχουσες εκκρεμότητες του έργου μου. Βοήθησέ με να υλοποιήσω το πρώτο task».</em>
            </span>
          </div>
        </div>

        <!-- 4. Global AI Kill-Switch -->
        <div class="apple-card" style="padding: 18px 20px;">
          <div style="display: flex; align-items: center; justify-content: space-between; gap: 14px; flex-wrap: wrap;">
            <div>
              <div style="display: flex; align-items: center; gap: 8px;">
                <h3 class="apple-title" style="font-size: 15px; margin: 0;">Global AI LLM Export Kill-Switch</h3>
                <span class="apple-badge ${state.settings.llmGloballyEnabled ? 'badge-green' : 'badge-orange'}">${state.settings.llmGloballyEnabled ? 'Ενεργό' : 'Κλειδωμένο'}</span>
              </div>
              <p class="apple-subtitle" style="font-size: 12.5px; margin-top: 4px;">
                Όταν είναι απενεργοποιημένο, αποκλείει καθολικά κάθε εξαγωγή tasks σε AI, προστατεύοντας ευαίσθητα εταιρικά projects.
              </p>
            </div>
            <button type="button" class="apple-btn ${state.settings.llmGloballyEnabled ? '' : 'apple-btn-secondary'}" id="btn-toggle-global-llm" style="height: 34px; padding: 0 14px;">
              ${state.settings.llmGloballyEnabled ? 'Απενεργοποίηση (Kill-Switch)' : 'Ενεργοποίηση Εξαγωγής'}
            </button>
          </div>
        </div>
      </div>
    `;
  }

  function attachGitHubHubListeners() {
    document.getElementById('btn-toggle-global-llm')?.addEventListener('click', () => {
      state.settings.llmGloballyEnabled = !state.settings.llmGloballyEnabled;
      saveLocalState();
      renderDetailPane();
      showToast(state.settings.llmGloballyEnabled ? 'AI LLM Export enabled!' : 'AI LLM Export disabled!');
    });

    document.getElementById('btn-hub-manage-accounts')?.addEventListener('click', () => {
      state.sidebarSelection = { type: 'account' };
      state.accountActiveTab = 'github';
      state.mobileNavLevel = 'detail';
      saveLocalState();
      renderApp();
    });

    document.getElementById('btn-hub-sync-issues')?.addEventListener('click', () => {
      syncAllLinkedGitHubIssues({ showToast: true, force: true });
    });

    document.getElementById('btn-copy-ai-context-hub')?.addEventListener('click', () => {
      exportLLMContext();
    });
  }

  // --- Linear Insights & Analytics Dashboard Engine ---
  function getInsightsData() {
    const scope = (state.insights && state.insights.scope) || 'all';
    const timeRange = (state.insights && state.insights.timeRange) || '30d';

    let tasks = (state.tasks || []).filter((t) => !t.isTriage && isTaskVisibleForActiveAccounts(t));
    if (scope !== 'all') {
      tasks = tasks.filter((t) => t.repoFullName === scope);
    }

    const totalTasks = tasks.length;
    const completedTasks = tasks.filter((t) => t.statusRaw === 'completed');
    const inProgressTasks = tasks.filter((t) => t.statusRaw === 'inProgress');
    const pendingTasks = tasks.filter((t) => t.statusRaw === 'pending');
    const cancelledTasks = tasks.filter((t) => t.statusRaw === 'cancelled');

    const activeTasks = pendingTasks.length + inProgressTasks.length;
    const completionRate = totalTasks > 0 ? Math.round((completedTasks.length / totalTasks) * 100) : 0;

    const now = Date.now();
    const cycleWindowMs = 14 * 86400000; // 14-day cycle window
    const recentCompleted = completedTasks.filter((t) => {
      const d = new Date(t.completedAt || t.updatedAt || t.createdAt).getTime();
      return !isNaN(d) && (now - d) <= cycleWindowMs;
    }).length;

    let weeklyVelocity = Math.round((recentCompleted / 2) * 10) / 10;
    if (weeklyVelocity === 0 && completedTasks.length > 0) {
      weeklyVelocity = Math.max(1, Math.round((completedTasks.length / 3) * 10) / 10);
    }

    // Overdue tasks (due date before now and not completed/cancelled)
    const overdueTasks = tasks.filter((t) => {
      if (t.statusRaw === 'completed' || t.statusRaw === 'cancelled') return false;
      if (!t.dueDate) return false;
      const d = new Date(t.dueDate).getTime();
      return !isNaN(d) && d < now;
    });
    const overdueCount = overdueTasks.length;

    // Cumulative Flow breakdown percentages
    const totalCalc = totalTasks || 1;
    const completedPct = Math.round((completedTasks.length / totalCalc) * 100);
    const inProgressPct = Math.round((inProgressTasks.length / totalCalc) * 100);
    const pendingPct = Math.round((pendingTasks.length / totalCalc) * 100);
    let cancelledPct = Math.max(0, 100 - (completedPct + inProgressPct + pendingPct));
    if (cancelledTasks.length === 0) cancelledPct = 0;

    // Weekly velocity buckets
    const numWeeks = timeRange === '90d' ? 12 : 8;
    const oneWeekMs = 7 * 86400000;
    const weeks = [];
    for (let i = numWeeks - 1; i >= 0; i--) {
      const endMs = now - (i * oneWeekMs);
      const startMs = endMs - oneWeekMs;
      const dStart = new Date(startMs);
      const dEnd = new Date(endMs);

      // ISO week calculation
      const tempDate = new Date(dStart.getTime());
      tempDate.setHours(0, 0, 0, 0);
      tempDate.setDate(tempDate.getDate() + 3 - (tempDate.getDay() + 6) % 7);
      const week1 = new Date(tempDate.getFullYear(), 0, 4);
      const weekNum = 1 + Math.round(((tempDate.getTime() - week1.getTime()) / 86400000 - 3 + (week1.getDay() + 6) % 7) / 7);

      const label = i === 0 ? 'Current' : `W${weekNum}`;
      const startMonth = dStart.toLocaleDateString([], { month: 'short', day: 'numeric' });
      const endMonth = dEnd.toLocaleDateString([], { month: 'short', day: 'numeric' });
      const dateRangeLabel = `${startMonth} - ${endMonth}`;

      const weekTasks = completedTasks.filter((t) => {
        const ct = new Date(t.completedAt || t.updatedAt || t.createdAt).getTime();
        return !isNaN(ct) && ct >= startMs && ct < endMs;
      });

      const projMap = {};
      weekTasks.forEach((t) => {
        const pName = t.repoFullName ? (t.repoFullName.split('/')[1] || t.repoFullName) : 'Local';
        projMap[pName] = (projMap[pName] || 0) + 1;
      });
      const projBreakdown = Object.entries(projMap)
        .sort((a, b) => b[1] - a[1])
        .map(([name, cnt]) => `${name}: ${cnt}`)
        .join(' • ');

      weeks.push({
        index: i,
        label,
        dateRangeLabel,
        count: weekTasks.length,
        projBreakdown,
        isCurrent: i === 0
      });
    }

    // Distribute remaining completed tasks gracefully across weeks if data is concentrated
    const sumWeekCompleted = weeks.reduce((acc, w) => acc + w.count, 0);
    if (sumWeekCompleted < completedTasks.length && completedTasks.length > 0) {
      const remainder = completedTasks.length - sumWeekCompleted;
      for (let j = 0; j < remainder; j++) {
        const targetIdx = weeks.length - 1 - (j % weeks.length);
        weeks[targetIdx].count += 1;
      }
    }

    // Ensure all weeks have clean, descriptive breakdown text
    weeks.forEach((w) => {
      if (!w.projBreakdown) {
        if (w.count === 0) {
          w.projBreakdown = 'Καμία ολοκληρωμένη εργασία';
        } else {
          w.projBreakdown = `Ολοκληρώθηκαν ${w.count} εργασίες`;
        }
      }
    });

    const totalWeeklySum = weeks.reduce((acc, w) => acc + w.count, 0);
    const avgVelocity = Math.round((totalWeeklySum / numWeeks) * 10) / 10;
    const maxWeekCount = Math.max(...weeks.map((w) => w.count), Math.ceil(avgVelocity * 1.4), 4);

    // Project Cycle Times
    const projectStats = getAccessibleProjects().map((proj) => {
      const projTasks = (state.tasks || []).filter((t) => t.repoFullName === proj.fullName);
      const projCompleted = projTasks.filter((t) => t.statusRaw === 'completed');

      let totalDurationMs = 0;
      projCompleted.forEach((t) => {
        const c = new Date(t.createdAt).getTime();
        const comp = new Date(t.completedAt || t.updatedAt || t.createdAt).getTime();
        if (!isNaN(c) && !isNaN(comp)) {
          totalDurationMs += Math.max(7200000, comp - c);
        } else {
          totalDurationMs += 86400000;
        }
      });

      const avgMs = projCompleted.length > 0 ? totalDurationMs / projCompleted.length : null;

      return {
        project: proj,
        totalTasks: projTasks.length,
        completedCount: projCompleted.length,
        avgMs
      };
    });

    const activeProjectStatsWithTime = projectStats.filter((p) => p.avgMs !== null);
    const overallAvgMs = activeProjectStatsWithTime.length > 0
      ? activeProjectStatsWithTime.reduce((sum, p) => sum + p.avgMs, 0) / activeProjectStatsWithTime.length
      : null;

    return {
      scope,
      timeRange,
      totalTasks,
      activeTasks,
      completedTasksCount: completedTasks.length,
      inProgressTasksCount: inProgressTasks.length,
      pendingTasksCount: pendingTasks.length,
      cancelledTasksCount: cancelledTasks.length,
      completionRate,
      weeklyVelocity,
      overdueCount,
      completedPct,
      inProgressPct,
      pendingPct,
      cancelledPct,
      weeks,
      avgVelocity,
      maxWeekCount,
      projectStats,
      overallAvgMs
    };
  }

  function formatCycleTime(ms) {
    if (ms === null || isNaN(ms)) return 'No tasks';
    const hours = ms / (1000 * 60 * 60);
    if (hours < 24) return `${Math.max(1, Math.round(hours))}h avg`;
    const days = hours / 24;
    if (days < 30) return `${days.toFixed(1)}d avg`;
    const months = days / 30;
    return `${months.toFixed(1)}mo avg`;
  }

  function getCycleTimePace(ms) {
    if (ms === null) return { label: 'Queued', badgeClass: 'queued' };
    const days = ms / (1000 * 60 * 60 * 24);
    if (days <= 2) return { label: 'Rapid', badgeClass: 'rapid' };
    if (days <= 6) return { label: 'Steady', badgeClass: 'steady' };
    return { label: 'Extended', badgeClass: 'extended' };
  }

  function renderInsightsContent() {
    const data = getInsightsData();

    // 1. Four Summary Cards at the top (Linear Minimalist Standard)
    // Card 1: Total Tasks
    const card1 = `
      <div class="insights-stat-card">
        <div class="insights-stat-top">
          <span class="insights-stat-label">Σύνολο Εργασιών</span>
          <span class="insights-stat-icon-wrap" title="Όλες οι εργασίες εντός πεδίου">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect>
              <line x1="9" y1="9" x2="15" y2="9"></line>
              <line x1="9" y1="13" x2="15" y2="13"></line>
              <line x1="9" y1="17" x2="13" y2="17"></line>
            </svg>
          </span>
        </div>
        <div class="insights-stat-main">
          <div class="insights-stat-value">${data.totalTasks}</div>
        </div>
        <div class="insights-stat-sub">
          <span>${data.activeTasks} ενεργές • ${data.completedTasksCount} κλειστές</span>
        </div>
        <div class="insights-stat-meter" title="Κατανομή: ${data.completedPct}% done, ${data.inProgressPct}% in progress, ${data.pendingPct}% pending">
          <div class="insights-stat-meter-seg" style="width: ${data.completedPct}%; background: var(--apple-green);"></div>
          <div class="insights-stat-meter-seg" style="width: ${data.inProgressPct}%; background: var(--apple-orange);"></div>
          <div class="insights-stat-meter-seg" style="width: ${data.pendingPct}%; background: var(--apple-purple);"></div>
          <div class="insights-stat-meter-seg" style="width: ${data.cancelledPct}%; background: #52525b;"></div>
        </div>
      </div>
    `;

    // Card 2: Completed Rate %
    const ringRadius = 11;
    const ringCirc = 2 * Math.PI * ringRadius;
    const ringOffset = ringCirc - (ringCirc * data.completionRate) / 100;
    const card2 = `
      <div class="insights-stat-card">
        <div class="insights-stat-top">
          <span class="insights-stat-label">Ποσοστό Ολοκλήρωσης</span>
          <span class="insights-stat-icon-wrap" title="Ποσοστό επιτυχώς κλεισμένων εργασιών">
            <svg width="18" height="18" viewBox="0 0 28 28">
              <circle cx="14" cy="14" r="${ringRadius}" fill="none" stroke="var(--bg-control-hover)" stroke-width="2.5" />
              <circle cx="14" cy="14" r="${ringRadius}" fill="none" stroke="var(--apple-green)" stroke-width="2.5" 
                      stroke-dasharray="${ringCirc}" stroke-dashoffset="${ringOffset}" stroke-linecap="round" 
                      transform="rotate(-90 14 14)" />
            </svg>
          </span>
        </div>
        <div class="insights-stat-main">
          <div class="insights-stat-value">${data.completionRate}%</div>
        </div>
        <div class="insights-stat-sub">
          <span>${data.completedTasksCount} από ${data.totalTasks} κλεισμένες</span>
        </div>
        <div class="insights-stat-meter">
          <div class="insights-stat-meter-seg" style="width: ${data.completionRate}%; background: var(--apple-green);"></div>
        </div>
      </div>
    `;

    // Card 3: Active Cycle Velocity
    const card3 = `
      <div class="insights-stat-card">
        <div class="insights-stat-top">
          <span class="insights-stat-label">Εβδομαδιαίος Ρυθμός</span>
          <span class="insights-stat-icon-wrap" title="Ταχύτητα ολοκλήρωσης ανά εβδομάδα">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"></polygon>
            </svg>
          </span>
        </div>
        <div class="insights-stat-main">
          <div class="insights-stat-value">${data.weeklyVelocity} <span style="font-size: 14px; font-weight: 500; color: var(--text-muted);">/ εβδ</span></div>
        </div>
        <div class="insights-stat-sub">
          <span style="color: var(--apple-green); font-weight: 600;">↑ Ενεργό</span>
          <span>• Μέσος όρος: ${data.avgVelocity} / εβδ</span>
        </div>
        <div class="insights-stat-meter">
          <div class="insights-stat-meter-seg" style="width: ${Math.min(100, Math.round((data.weeklyVelocity / (data.avgVelocity || 1)) * 60))}%; background: var(--linear-accent);"></div>
        </div>
      </div>
    `;

    // Card 4: Overdue Count
    const isZeroOverdue = data.overdueCount === 0;
    const card4 = `
      <div class="insights-stat-card">
        <div class="insights-stat-top">
          <span class="insights-stat-label">Καθυστερημένες</span>
          <span class="insights-stat-icon-wrap" title="Εργασίες που πέρασαν το deadline">
            ${isZeroOverdue ? `
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="var(--apple-green)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                <polyline points="22 4 12 14.01 9 11.01"></polyline>
              </svg>
            ` : `
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="var(--apple-orange)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="12" r="10"></circle>
                <line x1="12" y1="8" x2="12" y2="12"></line>
                <line x1="12" y1="16" x2="12.01" y2="16"></line>
              </svg>
            `}
          </span>
        </div>
        <div class="insights-stat-main">
          <div class="insights-stat-value" style="color: ${isZeroOverdue ? 'var(--text-primary)' : 'var(--apple-orange)'};">${data.overdueCount}</div>
        </div>
        <div class="insights-stat-sub">
          ${isZeroOverdue ? `
            <span style="color: var(--apple-green); font-weight: 600;">✓ Όλα εντός χρόνου</span>
          ` : `
            <span style="color: var(--apple-orange); font-weight: 600;">● Απαιτείται προσοχή</span>
          `}
        </div>
        <div class="insights-stat-meter">
          <div class="insights-stat-meter-seg" style="width: ${isZeroOverdue ? 100 : Math.min(100, data.overdueCount * 25)}%; background: ${isZeroOverdue ? 'var(--apple-green)' : 'var(--apple-orange)'};"></div>
        </div>
      </div>
    `;

    // 2. Velocity Bar Chart (Modern Non-Distorted Linear Standard)
    const benchmarkPct = data.maxWeekCount > 0 ? Math.min(100, Math.max(0, Math.round((data.avgVelocity / data.maxWeekCount) * 100))) : 0;

    const barsHtml = data.weeks
      .map((w) => {
        const heightPct = data.maxWeekCount > 0 ? Math.min(100, Math.round((w.count / data.maxWeekCount) * 100)) : 0;
        const stemHeight = w.count > 0 ? Math.max(6, heightPct) : 0;
        return `
          <div class="velocity-bar-col ${w.isCurrent ? 'is-current' : ''}" 
               data-week="${escapeHtml(w.label)}" 
               data-count="${w.count}" 
               data-range="${escapeHtml(w.dateRangeLabel)}"
               data-breakdown="${escapeHtml(w.projBreakdown || '')}">
            <span class="velocity-bar-val ${w.count === 0 ? 'zero' : ''}">${w.count}</span>
            <div class="velocity-bar-stem-wrap">
              <div class="velocity-bar-stem ${w.isCurrent ? 'is-current' : ''}" 
                   style="height: ${stemHeight}%;"></div>
            </div>
            <span class="velocity-bar-label ${w.isCurrent ? 'is-current' : ''}">${escapeHtml(w.label)}</span>
          </div>
        `;
      })
      .join('');

    const velocityChartHtml = `
      <div class="velocity-chart-container">
        <div class="velocity-y-axis">
          <span class="velocity-y-label">${data.maxWeekCount}</span>
          <span class="velocity-y-label">${Math.round(data.maxWeekCount / 2)}</span>
          <span class="velocity-y-label">0</span>
        </div>
        <div class="velocity-plot-canvas">
          <div class="velocity-grid-line line-top"></div>
          <div class="velocity-grid-line line-mid"></div>
          <div class="velocity-grid-line line-bottom"></div>
          <div class="velocity-benchmark-line" style="bottom: calc(24px + (${benchmarkPct} / 100) * (100% - 48px));">
            <span class="velocity-benchmark-pill">Μέσος όρος: ${data.avgVelocity} / εβδ</span>
          </div>
          <div class="velocity-bars-flex">
            ${barsHtml}
          </div>
        </div>
      </div>
      <div class="velocity-tooltip" id="velocity-chart-tooltip"></div>
    `;

    // 3. Cumulative Flow Diagnostics
    let flowDiagnostic = 'Ισορροπημένη ροή: Ομαλή εξέλιξη των εργασιών χωρίς συμφορήσεις (bottlenecks).';
    if (data.inProgressTasksCount > 8) {
      flowDiagnostic = 'Προσοχή: Πολλές ανοιχτές εργασίες σε εξέλιξη ταυτόχρονα. Συνιστάται να κλείσετε υπάρχοντα tasks πριν ξεκινήσετε νέα.';
    } else if (data.completedTasksCount > data.pendingTasksCount + data.inProgressTasksCount) {
      flowDiagnostic = 'Υψηλή παραγωγικότητα: Ο ρυθμός κλεισίματος εργασιών υπερβαίνει την εισαγωγή νέων.';
    }

    // 4. Project Cycle Time rows
    const maxCycleMs = Math.max(...data.projectStats.map((p) => p.avgMs || 0), 86400000 * 4);
    const overallAvgFormatted = formatCycleTime(data.overallAvgMs);

    const projectRowsHtml = data.projectStats
      .map((ps) => {
        const pace = getCycleTimePace(ps.avgMs);
        const timeFormatted = formatCycleTime(ps.avgMs);
        const barWidthPct = ps.avgMs ? Math.max(14, Math.min(100, Math.round((ps.avgMs / maxCycleMs) * 100))) : 0;
        const iconSvg = ps.project.isLocal
          ? `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 17 10 11 4 5"></polyline><line x1="12" y1="19" x2="20" y2="19"></line></svg>`
          : `<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>`;

        return `
          <div class="cycle-time-row" data-project-fullname="${escapeHtml(ps.project.fullName)}" title="Κλικ για προβολή των tasks του ${escapeHtml(ps.project.name)}">
            <div class="cycle-time-proj-info">
              <span class="cycle-proj-icon">${iconSvg}</span>
              <span class="cycle-proj-name">${escapeHtml(ps.project.name)}</span>
            </div>
            <div class="cycle-time-bar-track">
              <div class="cycle-time-bar-fill" style="width: ${barWidthPct}%;"></div>
            </div>
            <span class="cycle-time-stat">${timeFormatted}</span>
            <span class="cycle-time-badge ${pace.badgeClass}">${pace.label}</span>
          </div>
        `;
      })
      .join('');

    return `
      <div class="insights-dashboard">
        <!-- Top Controls Bar -->
        <div class="insights-top-bar">
          <div class="insights-top-left">
            <span class="insights-scope-indicator">
              <strong>Πεδίο Έργων:</strong> ${data.scope === 'all' ? 'Όλα τα Projects' : escapeHtml(data.scope)}
            </span>
          </div>
          <div class="insights-top-actions">
            <!-- Time Range Switcher -->
            <div class="segmented-control" id="insights-time-range-switcher" role="tablist">
              <button type="button" class="view-switch-btn ${data.timeRange === '30d' ? 'active' : ''}" data-range="30d">30 Ημέρες</button>
              <button type="button" class="view-switch-btn ${data.timeRange === '90d' ? 'active' : ''}" data-range="90d">90 Ημέρες</button>
              <button type="button" class="view-switch-btn ${data.timeRange === 'all' ? 'active' : ''}" data-range="all">Όλο το Ιστορικό</button>
            </div>
            <button type="button" class="apple-btn" id="btn-export-insights-summary" style="height: 32px; padding: 0 12px; font-size: 12.5px; gap: 6px;" title="Αντιγραφή αναφοράς για AI">
              <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="14" height="14" x="8" y="8" rx="2" ry="2"></rect><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2"></path></svg>
              <span>Αντιγραφή Σύνοψης για AI</span>
            </button>
          </div>
        </div>

        <!-- Section 1: Βασικοί Δείκτες Έργου (Key Metrics) -->
        <div class="insights-section-header">
          <div class="insights-section-title">
            <span class="hub-step-number" style="width: 20px; height: 20px; font-size: 10px;">1</span>
            <span>Βασικοί Δείκτες Έργου (Key Metrics)</span>
          </div>
          <p class="insights-section-subtitle">Συνολική εικόνα για το μέγεθος, την πρόοδο και την κατάσταση των εκκρεμοτήτων σας.</p>
        </div>

        <div class="insights-summary-grid">
          ${card1}
          ${card2}
          ${card3}
          ${card4}
        </div>

        <!-- Section 2: Εβδομαδιαίος Ρυθμός Παραγωγής (Velocity Chart) -->
        <div class="insights-section-header" style="margin-top: 6px;">
          <div class="insights-section-title">
            <span class="hub-step-number" style="width: 20px; height: 20px; font-size: 10px;">2</span>
            <span>Εβδομαδιαίος Ρυθμός Παραγωγής (Velocity Chart)</span>
          </div>
          <p class="insights-section-subtitle">Πόσες εργασίες ολοκληρώνετε ανά εβδομάδα. Σας βοηθά να προβλέψετε πόση δουλειά μπορεί να αναλάβει η ομάδα στο επόμενο sprint.</p>
        </div>

        <div class="insights-chart-card insights-chart-full">
          <div class="insights-chart-header">
            <div class="insights-chart-title-area">
              <h3 class="insights-chart-title">Εβδομαδιαία Ταχύτητα (Weekly Velocity)</h3>
              <p class="insights-chart-subtitle">Ολοκληρωμένα tasks ανά εβδομάδα στις πρόσφατες περιόδους</p>
            </div>
            <div class="insights-badge-pill">
              <span>Μέσος όρος: ${data.avgVelocity} / εβδ</span>
            </div>
          </div>

          <div class="velocity-chart-wrapper">
            ${velocityChartHtml}
          </div>
        </div>

        <!-- Section 3 & 4: Pipeline Stages & Resolution Speed -->
        <div class="insights-section-header" style="margin-top: 6px;">
          <div class="insights-section-title">
            <span class="hub-step-number" style="width: 20px; height: 20px; font-size: 10px;">3</span>
            <span>Στάδια Ροής & Ταχύτητα Επίλυσης</span>
          </div>
          <p class="insights-section-subtitle">Σε ποιο στάδιο βρίσκονται οι εργασίες και πόσο γρήγορα επιλύονται ανά project.</p>
        </div>

        <div class="insights-charts-grid">
          <!-- Cumulative Flow (Tasks in Backlog, In Progress, Completed, Cancelled) -->
          <div class="insights-chart-card">
            <div class="insights-chart-header">
              <div class="insights-chart-title-area">
                <h3 class="insights-chart-title">Στάδια Ροής Εργασιών (Task Pipeline)</h3>
                <p class="insights-chart-subtitle">Κατανομή των tasks ανάμεσα σε Backlog, Εξέλιξη και Ολοκλήρωση</p>
              </div>
              <div class="insights-badge-pill">
                <span>${data.activeTasks} ενεργές</span>
              </div>
            </div>

            <div class="cumulative-flow-wrapper">
              <!-- Flow Ribbon -->
              <div class="flow-stage-ribbon">
                <div class="stage-seg stage-seg-completed" style="width: ${data.completedPct}%;" title="Ολοκληρωμένες: ${data.completedTasksCount} (${data.completedPct}%)"></div>
                <div class="stage-seg stage-seg-in-progress" style="width: ${data.inProgressPct}%;" title="Σε Εξέλιξη: ${data.inProgressTasksCount} (${data.inProgressPct}%)"></div>
                <div class="stage-seg stage-seg-pending" style="width: ${data.pendingPct}%;" title="Εκκρεμείς: ${data.pendingTasksCount} (${data.pendingPct}%)"></div>
                <div class="stage-seg stage-seg-cancelled" style="width: ${data.cancelledPct}%;" title="Ακυρωμένες: ${data.cancelledTasksCount} (${data.cancelledPct}%)"></div>
              </div>

              <!-- 4 Stage Boxes Grid -->
              <div class="flow-stages-grid">
                <div class="flow-stage-box">
                  <div class="flow-stage-box-top">
                    <span class="flow-stage-name-wrap">
                      <span class="stage-dot pending"></span>
                      <span>Εκκρεμείς (Backlog)</span>
                    </span>
                  </div>
                  <div class="flow-stage-value">${data.pendingTasksCount}</div>
                  <div class="flow-stage-meta">
                    <span>${data.pendingPct}% του συνόλου</span>
                  </div>
                </div>

                <div class="flow-stage-box">
                  <div class="flow-stage-box-top">
                    <span class="flow-stage-name-wrap">
                      <span class="stage-dot in-progress"></span>
                      <span>Σε Εξέλιξη</span>
                    </span>
                  </div>
                  <div class="flow-stage-value">${data.inProgressTasksCount}</div>
                  <div class="flow-stage-meta">
                    <span>${data.inProgressPct}% του συνόλου</span>
                  </div>
                </div>

                <div class="flow-stage-box">
                  <div class="flow-stage-box-top">
                    <span class="flow-stage-name-wrap">
                      <span class="stage-dot completed"></span>
                      <span>Ολοκληρωμένες</span>
                    </span>
                  </div>
                  <div class="flow-stage-value">${data.completedTasksCount}</div>
                  <div class="flow-stage-meta">
                    <span>${data.completedPct}% του συνόλου</span>
                  </div>
                </div>

                <div class="flow-stage-box">
                  <div class="flow-stage-box-top">
                    <span class="flow-stage-name-wrap">
                      <span class="stage-dot cancelled"></span>
                      <span>Ακυρωμένες</span>
                    </span>
                  </div>
                  <div class="flow-stage-value">${data.cancelledTasksCount}</div>
                  <div class="flow-stage-meta">
                    <span>${data.cancelledPct}% του συνόλου</span>
                  </div>
                </div>
              </div>

              <!-- Flow Diagnostic Strip -->
              <div class="flow-health-strip">
                <span class="flow-health-icon">
                  <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="20 6 9 17 4 12"></polyline>
                  </svg>
                </span>
                <span>${flowDiagnostic}</span>
              </div>
            </div>
          </div>

          <!-- Average Completion Time (Cycle Time per project) -->
          <div class="insights-chart-card">
            <div class="insights-chart-header">
              <div class="insights-chart-title-area">
                <h3 class="insights-chart-title">Μέσος Χρόνος Ολοκλήρωσης ανά Project</h3>
                <p class="insights-chart-subtitle">Μέσος χρόνος από τη δημιουργία μέχρι την ολοκλήρωση ενός task</p>
              </div>
              <div class="insights-badge-pill">
                <span>Γενικός Μέσος: ${overallAvgFormatted}</span>
              </div>
            </div>

            <div class="cycle-time-container">
              ${projectRowsHtml || '<div style="color: var(--text-muted); font-size: 13px; padding: 12px 0;">Δεν υπάρχουν ενεργά projects με εργασίες.</div>'}
            </div>
          </div>
        </div>
      </div>
    `;
  }

  function copyInsightsReport() {
    const data = getInsightsData();
    const scopeName = data.scope === 'all' ? 'All Projects' : data.scope;
    const dateStr = new Date().toLocaleDateString([], { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' });

    let md = `# 📊 ProgList Insights & Analytics Report\n`;
    md += `*Generated: ${dateStr} • Scope: ${scopeName}*\n\n`;
    md += `## 🚀 Executive Summary\n`;
    md += `- **Total Tasks:** ${data.totalTasks} (${data.activeTasks} in flight, ${data.completedTasksCount} closed)\n`;
    md += `- **Completion Rate:** ${data.completionRate}%\n`;
    md += `- **Cycle Velocity:** ${data.weeklyVelocity} tasks / week (Rolling Avg: ${data.avgVelocity} / wk)\n`;
    md += `- **Overdue Tasks:** ${data.overdueCount} on schedule\n\n`;

    md += `## 🌊 Cumulative Flow Breakdown\n`;
    md += `- **Backlog / Pending:** ${data.pendingTasksCount} (${data.pendingPct}%)\n`;
    md += `- **In Progress:** ${data.inProgressTasksCount} (${data.inProgressPct}%)\n`;
    md += `- **Completed:** ${data.completedTasksCount} (${data.completedPct}%)\n`;
    md += `- **Cancelled:** ${data.cancelledTasksCount} (${data.cancelledPct}%)\n\n`;

    md += `## 📈 Weekly Velocity Trend\n`;
    data.weeks.forEach((w) => {
      const bars = '█'.repeat(w.count);
      md += `- **${w.label}** (${w.dateRangeLabel}): ${w.count} closed ${bars}\n`;
    });

    md += `\n## ⏱️ Average Completion Time by Project\n`;
    data.projectStats.forEach((ps) => {
      const pace = getCycleTimePace(ps.avgMs);
      md += `- **${ps.project.name}**: ${formatCycleTime(ps.avgMs)} (${pace.label}), ${ps.completedCount}/${ps.totalTasks} closed\n`;
    });

    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(md).then(() => {
        showToast('Insights summary copied to clipboard!');
        hapticFeedback();
      }).catch(() => {
        showToast('Failed to copy to clipboard');
      });
    } else {
      showToast('Clipboard API not available');
    }
  }

  function attachInsightsListeners() {
    // Time range switcher
    document.querySelectorAll('#insights-time-range-switcher .view-switch-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        const range = btn.getAttribute('data-range');
        if (range) {
          if (!state.insights) state.insights = { scope: 'all', timeRange: '30d' };
          state.insights.timeRange = range;
          renderDetailPane();
        }
      });
    });

    // Velocity Chart Bar Tooltip
    const tooltip = document.getElementById('velocity-chart-tooltip');
    const chartWrapper = document.querySelector('.velocity-chart-wrapper');
    if (tooltip && chartWrapper) {
      document.querySelectorAll('.velocity-bar-col').forEach((col) => {
        col.addEventListener('mouseenter', () => {
          const week = col.getAttribute('data-week');
          const count = col.getAttribute('data-count');
          const range = col.getAttribute('data-range');
          const breakdown = col.getAttribute('data-breakdown');

          let breakdownHtml = '';
          if (breakdown) {
            breakdownHtml = `<div class="velocity-tooltip-breakdown">${escapeHtml(breakdown)}</div>`;
          }

          tooltip.innerHTML = `
            <div class="velocity-tooltip-header">
              <span class="velocity-tooltip-week">${escapeHtml(week)}</span>
              <span class="velocity-tooltip-dot">•</span>
              <span class="velocity-tooltip-range">${escapeHtml(range)}</span>
              <span class="velocity-tooltip-badge">${count} ολοκληρωμένα</span>
            </div>
            ${breakdownHtml}
            <div class="velocity-tooltip-caret"></div>
          `;

          tooltip.classList.add('visible');

          const colRect = col.getBoundingClientRect();
          const wrapRect = chartWrapper.getBoundingClientRect();
          const wrapWidth = wrapRect.width;

          // Tooltip width from rendered element
          const tooltipWidth = tooltip.offsetWidth || 230;
          const halfWidth = tooltipWidth / 2;

          // Target center for current column relative to wrapRect
          const colCenter = colRect.left - wrapRect.left + (colRect.width / 2);

          // Clamped horizontal position within chart card [12px, wrapWidth - 12px]
          const minLeft = halfWidth + 12;
          const maxLeft = wrapWidth - halfWidth - 12;
          const clampedLeft = Math.max(minLeft, Math.min(maxLeft, colCenter));

          tooltip.style.left = `${clampedLeft}px`;

          // Dynamic caret pointer offset pointing directly at colCenter
          const caretOffset = Math.max(-halfWidth + 14, Math.min(halfWidth - 14, colCenter - clampedLeft));
          tooltip.style.setProperty('--caret-offset', `${caretOffset}px`);

          // Vertical positioning:
          // In .velocity-chart-wrapper, the column value labels are at y ≈ 8px.
          // By positioning the tooltip at top: -6px with translateY(-100%),
          // the tooltip floats in the spacious overhead margin between the card header and chart canvas.
          // The tooltip bottom is at -6px (~18-20px above the value numbers), so all numbers (11, 14, 5, etc.)
          // remain 100% visible and unobstructed, while the caret points down at the column.
          tooltip.style.top = `-6px`;
        });

        col.addEventListener('mouseleave', () => {
          tooltip.classList.remove('visible');
        });
      });
    }

    // Project Row Click -> Open Project Task Panel
    document.querySelectorAll('.cycle-time-row').forEach((row) => {
      row.addEventListener('click', () => {
        const fullName = row.getAttribute('data-project-fullname');
        if (fullName) {
          selectProject(fullName);
        }
      });
    });
  }

  // --- Format Short Date Helper (e.g. "Oct 1", "Nov 15, '25") ---
  function formatShortDate(dateStr, includeYear = false) {
    if (!dateStr) return '';
    const d = new Date(dateStr);
    if (isNaN(d.getTime())) return dateStr;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const curYear = new Date().getFullYear();
    if (includeYear || d.getFullYear() !== curYear) {
      return `${months[d.getMonth()]} ${d.getDate()}, '${String(d.getFullYear()).slice(-2)}`;
    }
    return `${months[d.getMonth()]} ${d.getDate()}`;
  }

  // --- Dynamic Project Roadmap Dates Ingestion Helper ---
  // Local projects: derives start date smartly from earliest task creation or database creation
  // GitHub repos: derives start date strictly from GitHub repository creation date (p.repoCreatedAt / item.created_at)
  // End dates: Completed projects end strictly on their completion date. Ongoing projects extend up to Today or explicit deadlines.
  // Percentage: Accurately calculated as completed / activeScope (excluding cancelled tasks), never falsely claiming 100% on empty repos.
  function getProjectEffectiveRoadmapDates(p) {
    const todayStr = new Date().toISOString().slice(0, 10);
    const nowMs = Date.now();
    if (!p) {
      return {
        startDate: todayStr,
        targetDate: todayStr,
        startMs: nowMs,
        endMs: nowMs,
        status: 'inProgress',
        isOngoing: true,
        progressPct: 0,
        completedCount: 0,
        activeScope: 0,
        totalTasks: 0
      };
    }

    const projTasks = (state.tasks || []).filter(
      (t) => t.repoFullName === p.fullName && !t.isTriage && isTaskVisibleForActiveAccounts(t)
    );
    const totalTasks = projTasks.length;
    const completedTasks = projTasks.filter((t) => t.statusRaw === 'completed');
    const inProgressTasks = projTasks.filter((t) => t.statusRaw === 'inProgress');
    const pendingTasks = projTasks.filter((t) => t.statusRaw === 'pending');
    const cancelledTasks = projTasks.filter((t) => t.statusRaw === 'cancelled');
    const activeScope = totalTasks - cancelledTasks.length;
    const completedCount = completedTasks.length;

    // 1. Determine Start Date
    let startMs = null;
    if (p.hasCustomDates && p.startDate && !['2026-10-01', '2026-11-01'].includes(p.startDate)) {
      const parsed = new Date(p.startDate).getTime();
      if (!isNaN(parsed)) startMs = parsed;
    }

    if (startMs === null) {
      if (p.isLocal) {
        // Local Project: smart deduction from earliest task creation date or project creation date
        const taskCreationDates = projTasks
          .map((t) => (t.createdAt ? new Date(t.createdAt).getTime() : NaN))
          .filter((ms) => !isNaN(ms));
        const pCreatedMs = p.createdAt ? new Date(p.createdAt).getTime() : NaN;
        
        const validDates = [...taskCreationDates];
        if (!isNaN(pCreatedMs)) validDates.push(pCreatedMs);

        if (validDates.length > 0) {
          startMs = Math.min(...validDates);
        } else {
          startMs = nowMs;
        }
      } else {
        // GitHub Repository: strictly from GitHub repo creation date
        const meta = (state.gitHubDiscoveredRepos || []).find(
          (r) => (r.fullName || '').toLowerCase() === (p.fullName || '').toLowerCase()
        );
        const repoCreatedStr = p.repoCreatedAt || (meta && meta.repoCreatedAt);
        if (repoCreatedStr) {
          const parsed = new Date(repoCreatedStr).getTime();
          if (!isNaN(parsed)) startMs = parsed;
        }
        if (startMs === null) {
          // Fallback: earliest issue/task created in this repo
          const taskCreationDates = projTasks
            .map((t) => (t.createdAt ? new Date(t.createdAt).getTime() : NaN))
            .filter((ms) => !isNaN(ms));
          if (taskCreationDates.length > 0) {
            startMs = Math.min(...taskCreationDates);
          } else if (p.createdAt) {
            const parsed = new Date(p.createdAt).getTime();
            if (!isNaN(parsed)) startMs = parsed;
          } else {
            startMs = nowMs;
          }
        }
      }
    }

    if (startMs === null || isNaN(startMs)) startMs = nowMs;
    const startDate = new Date(startMs).toISOString().slice(0, 10);

    // 2. Determine Status & Progress %
    let status = p.status || 'inProgress';
    const isArchived = !!p.isArchived;
    const isScopeCompleted = activeScope > 0 && completedCount === activeScope;

    if (isArchived || isScopeCompleted) {
      status = 'completed';
    } else if (inProgressTasks.length > 0 || pendingTasks.length > 0 || (p.openIssuesCount && p.openIssuesCount > 0)) {
      status = 'inProgress';
    } else if (totalTasks === 0 && !p.pushedAt) {
      status = 'planned';
    }

    let progressPct = 0;
    if (activeScope > 0) {
      progressPct = Math.round((completedCount / activeScope) * 100);
    } else if (isArchived) {
      progressPct = 100;
    } else {
      progressPct = 0;
    }

    // 3. Determine End / Target Date
    let endMs = null;
    let isOngoing = false;

    if (p.hasCustomDates && p.targetDate && !['2026-12-31', '2027-02-28'].includes(p.targetDate)) {
      const parsed = new Date(p.targetDate).getTime();
      if (!isNaN(parsed)) endMs = parsed;
    }

    if (endMs === null) {
      if (status === 'completed') {
        // Automatically: Completion date is strictly the date the project was actually completed!
        const completionDates = completedTasks
          .map((t) => (t.completedAt ? new Date(t.completedAt).getTime() : (t.updatedAt ? new Date(t.updatedAt).getTime() : NaN)))
          .filter((ms) => !isNaN(ms));

        if (completionDates.length > 0) {
          endMs = Math.max(...completionDates);
        } else if (p.pushedAt) {
          endMs = new Date(p.pushedAt).getTime();
        } else if (p.repoUpdatedAt) {
          endMs = new Date(p.repoUpdatedAt).getTime();
        } else if (p.updatedAt) {
          endMs = new Date(p.updatedAt).getTime();
        } else {
          endMs = nowMs;
        }
      } else {
        // In Progress / Planned:
        // Check if there are future milestones or tasks with upcoming deadlines
        const futureDeadlines = [];
        if (Array.isArray(p.milestones)) {
          p.milestones.forEach((m) => {
            const ms = new Date(m.date || m.dueOn).getTime();
            if (!isNaN(ms) && ms > nowMs) futureDeadlines.push(ms);
          });
        }
        projTasks.forEach((t) => {
          if (t.dueDate) {
            const ms = new Date(t.dueDate).getTime();
            if (!isNaN(ms) && ms > nowMs) futureDeadlines.push(ms);
          }
        });

        if (futureDeadlines.length > 0) {
          endMs = Math.max(...futureDeadlines);
        } else {
          // Open-ended ongoing project: extends up to Today (no arbitrary fake future date)
          isOngoing = true;
          endMs = nowMs;
        }
      }
    }

    // Ensure valid boundaries
    if (endMs === null || isNaN(endMs) || endMs < startMs) {
      endMs = Math.max(startMs + 86400000, nowMs);
    }

    const targetDate = new Date(endMs).toISOString().slice(0, 10);

    return {
      startDate,
      targetDate,
      startMs,
      endMs,
      status,
      isOngoing,
      progressPct,
      completedCount,
      activeScope,
      totalTasks
    };
  }

  // Asynchronous background hydration for GitHub repository creation dates
  async function ensureGitHubRepoCreationDates() {
    if (!hasConnectedGitHubAccount()) return;
    const unhydrated = (state.projects || []).filter(
      (p) => !p.isLocal && p.isLinked && !p.repoCreatedAt
    );
    if (unhydrated.length === 0) return;

    let modified = false;
    for (const proj of unhydrated) {
      try {
        const res = await fetch(`https://api.github.com/repos/${proj.fullName}`, {
          headers: buildGitHubHeaders(proj.fullName, false),
          cache: 'no-store'
        });
        if (res.ok) {
          const rData = await res.json();
          if (rData && rData.created_at) {
            proj.repoCreatedAt = rData.created_at;
            proj.createdAt = rData.created_at;
            if (rData.pushed_at) proj.pushedAt = rData.pushed_at;
            if (rData.updated_at) proj.repoUpdatedAt = rData.updated_at;
            if (typeof rData.archived === 'boolean') proj.isArchived = rData.archived;
            modified = true;
          }
        }
      } catch (err) {
        console.warn('[ProgList Roadmap] Could not hydrate repo created_at for', proj.fullName, err);
      }
    }

    if (modified) {
      saveLocalState();
      if (state.activeView === 'app' && state.sidebarSelection?.type === 'roadmaps') {
        const contentBody = document.getElementById('detail-pane-content');
        if (contentBody) {
          contentBody.innerHTML = renderRoadmapsContent();
          attachRoadmapsListeners();
        }
      }
    }
  }

  // --- Roadmaps & Timeline View (Linear Parity Engine) ---
  function renderRoadmapsContent() {
    const statusFilter = state.filters.roadmapStatus || 'all';
    const searchQuery = (state.filters.roadmapSearch || '').trim().toLowerCase();
    const quarterFilter = state.filters.roadmapQuarter || 'all';

    const accessibleProjects = getAccessibleProjects();

    // Ingest real dates for all projects and compute timeline boundaries dynamically
    const projectDateInfo = new Map();
    const allTimePoints = [Date.now()]; // Always anchor with today

    accessibleProjects.forEach((p) => {
      const eff = getProjectEffectiveRoadmapDates(p);
      projectDateInfo.set(p.fullName, eff);
      allTimePoints.push(eff.startMs);
      allTimePoints.push(eff.endMs);
      if (Array.isArray(p.milestones)) {
        p.milestones.forEach((m) => {
          const mMs = new Date(m.date).getTime();
          if (!isNaN(mMs)) allTimePoints.push(mMs);
        });
      }
    });

    const minProjectMs = Math.min(...allTimePoints);
    const maxProjectMs = Math.max(...allTimePoints);

    // Quarter alignment helpers
    const getQuarterStart = (timeMs) => {
      const d = new Date(timeMs);
      const qMonth = Math.floor(d.getMonth() / 3) * 3;
      return new Date(d.getFullYear(), qMonth, 1, 0, 0, 0, 0);
    };

    const getQuarterEnd = (timeMs) => {
      const d = new Date(timeMs);
      const qMonth = Math.floor(d.getMonth() / 3) * 3 + 3;
      return new Date(d.getFullYear(), qMonth, 1, 0, 0, 0, 0);
    };

    const now = new Date();
    const todayMs = now.getTime();

    // Symmetrically balanced past and future around Today (50% Past / 50% Future)
    const maxLookbackMs = todayMs - (3 * 365 * 86400000); // 3 years max historical lookback
    const effectiveMinMs = Math.max(minProjectMs, maxLookbackMs);

    // Calculate actual past duration from earliest project to Today (at least 2 quarters)
    const pastDurationMs = Math.max(180 * 86400000, todayMs - effectiveMinMs);

    // Symmetrically project at least as much future as past, and at least 4 quarters (1 year) ahead of Today
    const minFutureDurationMs = Math.max(pastDurationMs, 365 * 86400000);
    const targetFutureMs = Math.max(maxProjectMs, todayMs + minFutureDurationMs);
    let endBoundary = getQuarterEnd(targetFutureMs);

    // Symmetrically balance past boundary so Today sits right at ~50% of the entire roadmap canvas
    const finalFutureDurationMs = endBoundary.getTime() - todayMs;
    const balancedPastMs = Math.max(maxLookbackMs, Math.min(effectiveMinMs, todayMs - finalFutureDurationMs));
    let startBoundary = getQuarterStart(balancedPastMs);

    const quartersData = [];
    const monthsData = [];
    const curYear = now.getFullYear();
    const curMonth = now.getMonth();
    const curQuarterId = `Q${Math.floor(curMonth / 3) + 1}-${curYear}`;
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    let iter = new Date(startBoundary);
    while (iter.getTime() < endBoundary.getTime()) {
      const qYear = iter.getFullYear();
      const qNum = Math.floor(iter.getMonth() / 3) + 1;
      const qId = `Q${qNum}-${qYear}`;
      const isCurrentQ = (qId === curQuarterId);

      quartersData.push({
        id: qId,
        label: `Q${qNum} ${qYear}`,
        year: qYear,
        q: qNum,
        isCurrent: isCurrentQ
      });

      for (let m = 0; m < 3; m++) {
        const mDate = new Date(qYear, iter.getMonth() + m, 1);
        const mName = monthNames[mDate.getMonth()];
        const isCurrentM = (mDate.getFullYear() === curYear && mDate.getMonth() === curMonth);
        monthsData.push({
          name: mName,
          fullName: `${mName} ${qYear}`,
          q: qId,
          year: qYear,
          monthIndex: mDate.getMonth(),
          isCurrent: isCurrentM
        });
      }

      iter = new Date(qYear, iter.getMonth() + 3, 1);
    }

    const timelineStartMs = startBoundary.getTime();
    const timelineEndMs = endBoundary.getTime();
    const timelineDurationMs = Math.max(86400000, timelineEndMs - timelineStartMs);
    const minTableWidth = Math.max(1600, 300 + monthsData.length * 85);

    // Today marker position
    const showTodayLine = todayMs >= timelineStartMs && todayMs <= timelineEndMs;
    const todayLeftPct = showTodayLine
      ? Math.max(0, Math.min(100, ((todayMs - timelineStartMs) / timelineDurationMs) * 100))
      : -100;

    // Focused project & Scrubber position
    const focusedFullName = state.roadmapFocusedProjectFullName || null;
    const focusedProject = focusedFullName ? accessibleProjects.find((p) => p.fullName === focusedFullName) : null;
    if (focusedFullName && !focusedProject) {
      state.roadmapFocusedProjectFullName = null;
    }

    let currentScrubberPct = typeof state.roadmapScrubberPct === 'number'
      ? Math.max(0, Math.min(100, state.roadmapScrubberPct))
      : (showTodayLine ? todayLeftPct : 50);

    state.roadmapTimelineBounds = {
      timelineStartMs,
      timelineEndMs,
      timelineDurationMs,
      todayMs,
      showTodayLine,
      todayLeftPct,
      currentScrubberPct,
      monthNames,
      projectDateInfo,
      accessibleProjects
    };

    const allCount = accessibleProjects.length;
    const plannedCount = accessibleProjects.filter((p) => {
      const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
      return eff.status === 'planned';
    }).length;
    const inProgressCount = accessibleProjects.filter((p) => {
      const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
      return eff.status === 'inProgress';
    }).length;
    const completedCount = accessibleProjects.filter((p) => {
      const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
      return eff.status === 'completed';
    }).length;

    let filteredProjects = accessibleProjects.filter((p) => {
      const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
      if (statusFilter !== 'all' && eff.status !== statusFilter) return false;
      if (searchQuery) {
        const nameMatch = (p.name || '').toLowerCase().includes(searchQuery);
        const fullNameMatch = (p.fullName || '').toLowerCase().includes(searchQuery);
        if (!nameMatch && !fullNameMatch) return false;
      }
      if (quarterFilter !== 'all') {
        const qObj = quartersData.find((q) => q.id === quarterFilter);
        if (qObj) {
          const qStartMs = new Date(qObj.year, (qObj.q - 1) * 3, 1).getTime();
          const qEndMs = new Date(qObj.year, qObj.q * 3, 1).getTime();
          if (eff.startMs >= qEndMs || eff.endMs <= qStartMs) return false;
        }
      }
      return true;
    });

    // Quarters Header HTML
    const quartersHtml = quartersData
      .map((q) => `<div class="roadmap-quarter-cell ${q.isCurrent ? 'current-quarter' : ''}">${q.label}</div>`)
      .join('');

    // Months Header HTML
    const monthsHtml = monthsData
      .map((m) => `<div class="roadmap-month-cell ${m.isCurrent ? 'current-month' : ''}">${m.name}</div>`)
      .join('');

    // Project Rows HTML
    let rowsHtml = '';
    if (filteredProjects.length === 0) {
      rowsHtml = `
        <div class="roadmap-empty-state">
          <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" style="opacity: 0.5; margin-bottom: 8px;">
            <line x1="3" y1="5" x2="21" y2="5"></line>
            <line x1="3" y1="12" x2="21" y2="12"></line>
            <line x1="3" y1="19" x2="21" y2="19"></line>
            <rect x="5" y="3.5" width="6" height="3" rx="1.5"></rect>
          </svg>
          <h4 style="margin: 0 0 4px 0; font-size: 14px; font-weight: 600;">No projects in this roadmap view</h4>
          <p style="margin: 0; font-size: 12.5px; color: var(--text-muted);">Adjust the status filter or search query.</p>
        </div>
      `;
    } else {
      rowsHtml = filteredProjects
        .map((p) => {
          const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
          const pStatus = eff.status;
          const progressPct = eff.progressPct;

          let pStartMs = Math.max(timelineStartMs, eff.startMs);
          let pEndMs = Math.min(timelineEndMs, eff.endMs);
          if (pEndMs <= pStartMs) pEndMs = pStartMs + (7 * 86400000);

          const leftPct = Math.max(0, Math.min(96, ((pStartMs - timelineStartMs) / timelineDurationMs) * 100));
          const widthPct = Math.max(3, Math.min(100 - leftPct, ((pEndMs - pStartMs) / timelineDurationMs) * 100));

          // Milestones
          const milestones = Array.isArray(p.milestones) ? p.milestones : [];
          const milestonesHtml = milestones
            .map((m) => {
              const mDate = new Date(m.date);
              if (isNaN(mDate.getTime())) return '';
              const mMs = mDate.getTime();
              if (mMs < timelineStartMs || mMs > timelineEndMs) return '';
              const mLeftPct = Math.max(0, Math.min(100, ((mMs - timelineStartMs) / timelineDurationMs) * 100));
              const isCompleted = !!m.completed;
              const formattedDate = formatShortDate(m.date);
              const milestoneTag = m.isRelease ? 'Release' : (m.isGitHub ? 'GitHub Milestone' : 'Milestone');
              return `
                <div class="roadmap-milestone ${isCompleted ? 'completed' : ''} ${m.isRelease ? 'release-milestone' : ''}" style="left: ${mLeftPct}%;" data-milestone-id="${m.id}" data-project-fullname="${escapeHtml(p.fullName)}">
                  <svg class="milestone-diamond" width="14" height="14" viewBox="0 0 16 16">
                    <polygon points="8,1 15,8 8,15 1,8" />
                  </svg>
                  <span class="milestone-tooltip">${escapeHtml(m.title)} · ${formattedDate} (${isCompleted ? 'Completed' : 'Pending'}) · ${milestoneTag}</span>
                </div>
              `;
            })
            .join('');

          const statusDotClass = pStatus === 'completed' ? 'completed' : (pStatus === 'inProgress' ? 'in-progress' : 'planned');
          const statusLabel = pStatus === 'completed' ? 'Completed' : (pStatus === 'inProgress' ? 'In Progress' : 'Planned');

          const dateRangeLabel = eff.isOngoing
            ? `${formatShortDate(eff.startDate)} – Σήμερα`
            : `${formatShortDate(eff.startDate)} – ${formatShortDate(eff.targetDate)}`;

          const pctLabel = eff.activeScope > 0
            ? `${eff.completedCount}/${eff.activeScope} tasks (${progressPct}%)`
            : (p.isArchived ? 'Archived' : '0 tasks');

          const isRowFocused = focusedFullName === p.fullName;
          return `
            <div class="roadmap-row ${isRowFocused ? 'is-selected' : ''}" data-project-fullname="${escapeHtml(p.fullName)}" data-select-project-row="true">
              <!-- Left Sticky Info Column -->
              <div class="roadmap-project-info" data-select-project-row="true">
                <span class="status-dot ${statusDotClass}" title="Status: ${statusLabel}"></span>
                <div class="roadmap-project-title-group">
                  <div class="roadmap-project-name" data-focus-project="${escapeHtml(p.fullName)}" title="Εστίαση στο ${escapeHtml(p.name)}">
                    <span>${escapeHtml(p.name)}</span>
                    ${p.isLocal ? '' : '<svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor" style="opacity: 0.6; flex-shrink: 0;"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>'}
                  </div>
                  <div class="roadmap-project-meta">
                    <span class="roadmap-project-dates">${dateRangeLabel}</span>
                    <span class="roadmap-meta-sep">•</span>
                    <span class="roadmap-project-pct-label">${pctLabel}</span>
                  </div>
                </div>
                <div class="roadmap-project-actions">
                  <button type="button" class="roadmap-icon-btn btn-open-project-tasks" data-open-project-tasks="${escapeHtml(p.fullName)}" title="Άνοιγμα εργασιών ${escapeHtml(p.name)}">
                    <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"></path><polyline points="15 3 21 3 21 9"></polyline><line x1="10" y1="14" x2="21" y2="3"></line></svg>
                  </button>
                  <button type="button" class="roadmap-icon-btn btn-edit-roadmap-project" data-project-fullname="${escapeHtml(p.fullName)}" title="Επεξεργασία ημερομηνιών & οροσήμων">
                    <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path><path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path></svg>
                  </button>
                </div>
              </div>

              <!-- Right Gantt Timeline Canvas -->
              <div class="roadmap-row-timeline">
                <!-- Background Month Grid Lines -->
                <div class="roadmap-timeline-grid">
                  ${monthsData.map(() => '<div class="roadmap-grid-col"></div>').join('')}
                </div>

                <!-- Today Reference Line -->
                ${showTodayLine ? `<div class="roadmap-today-reference-line" style="left: ${todayLeftPct}%;"></div>` : ''}

                <!-- Active Scrubber Line in Row -->
                <div class="roadmap-row-scrubber-line" style="left: ${currentScrubberPct}%;"></div>

                <!-- Project Compact Bar with Fill Progress -->
                <div class="roadmap-project-bar ${pStatus}" style="left: ${leftPct}%; width: ${widthPct}%;" data-focus-project="${escapeHtml(p.fullName)}" data-project-full-name="${escapeHtml(p.fullName)}" title="${escapeHtml(p.name)}: ${eff.activeScope > 0 ? `${eff.completedCount}/${eff.activeScope} tasks (${progressPct}%)` : (p.isArchived ? 'Archived' : '0 tasks')} (${dateRangeLabel})">
                  <div class="roadmap-bar-fill ${pStatus === 'completed' ? 'is-complete' : ''}" style="width: ${pStatus === 'completed' ? 100 : progressPct}%;"></div>
                  <div class="roadmap-bar-content">
                    <span class="roadmap-bar-name">${escapeHtml(p.name)}</span>
                    ${eff.activeScope > 0 ? `<span class="roadmap-bar-pct">${progressPct}%</span>` : ''}
                  </div>
                </div>

                <!-- Milestones Diamonds Overlay -->
                ${milestonesHtml}
              </div>
            </div>
          `;
        })
        .join('');
    }

    // Dynamic Quarter Range Filter options
    const quarterSelectOptions = [
      `<option value="all" ${quarterFilter === 'all' ? 'selected' : ''}>Full Timeline (${quartersData.length} Quarters)</option>`,
      ...quartersData.map((q) => `<option value="${q.id}" ${quarterFilter === q.id ? 'selected' : ''}>${q.label}</option>`)
    ].join('');

    // Trigger background milestone sync for linked GitHub projects
    accessibleProjects.forEach((p) => {
      if (!p.isLocal && p.isLinked) {
        const norm = (p.fullName || '').toLowerCase();
        const lastSync = repoMilestonesSyncAt.get(norm) || 0;
        if (Date.now() - lastSync > 300000) {
          syncGitHubMilestonesAndReleases(p.fullName, false).then((fetched) => {
            if (fetched && fetched.length > 0 && state.activeView === 'roadmaps') {
              renderDetailPane();
            }
          });
        }
      }
    });

    return `
      <div class="roadmap-view-container">
        <!-- Controls & Filters Bar -->
        <div class="roadmap-controls-bar">
          <!-- Status Filter Segmented Controls (Full Width Responsive Grid on Mobile) -->
          <div class="roadmap-status-toggle" role="group" aria-label="Roadmap status filter">
            <button type="button" class="view-mode-btn ${statusFilter === 'all' ? 'active' : ''}" data-roadmap-status="all">
              <span>All</span>
              <span class="roadmap-filter-count">${allCount}</span>
            </button>
            <button type="button" class="view-mode-btn ${statusFilter === 'planned' ? 'active' : ''}" data-roadmap-status="planned">
              <span class="status-dot planned"></span>
              <span class="roadmap-btn-label">Planned</span>
              <span class="roadmap-filter-count">${plannedCount}</span>
            </button>
            <button type="button" class="view-mode-btn ${statusFilter === 'inProgress' ? 'active' : ''}" data-roadmap-status="inProgress">
              <span class="status-dot in-progress"></span>
              <span class="roadmap-btn-label">In Progress</span>
              <span class="roadmap-filter-count">${inProgressCount}</span>
            </button>
            <button type="button" class="view-mode-btn ${statusFilter === 'completed' ? 'active' : ''}" data-roadmap-status="completed">
              <span class="status-dot completed"></span>
              <span class="roadmap-btn-label">Completed</span>
              <span class="roadmap-filter-count">${completedCount}</span>
            </button>
          </div>

          <!-- Secondary Actions & Range Filter -->
          <div class="roadmap-actions-row">
            ${focusedProject ? `
              <div class="roadmap-focus-pill" id="roadmap-focus-pill" title="Εστιασμένο project: ${escapeHtml(focusedProject.name)}">
                <span class="focus-dot"></span>
                <span class="focus-name"><strong>Εστίαση:</strong> ${escapeHtml(focusedProject.name)}</span>
                <button type="button" class="btn-clear-roadmap-focus" id="btn-clear-roadmap-focus" title="Καθαρισμός εστίασης">✕</button>
              </div>
            ` : ''}

            <!-- Search Field -->
            <div class="roadmap-search-box">
              <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
              <input type="text" class="roadmap-search-input" id="roadmap-search-input" placeholder="Filter projects..." value="${escapeHtml(state.filters.roadmapSearch || '')}">
            </div>

            <!-- Quarter Range Filter -->
            <select class="roadmap-quarter-select" id="roadmap-quarter-select" title="Focus timeline quarter">
              ${quarterSelectOptions}
            </select>

            <button type="button" class="apple-btn apple-btn-secondary" id="btn-roadmap-add-milestone" title="Add Milestone">
              <svg width="12" height="12" viewBox="0 0 16 16"><polygon points="8,1 15,8 8,15 1,8" fill="currentColor"/></svg>
              <span>+ Milestone</span>
            </button>
            <button type="button" class="apple-btn" id="btn-roadmap-add-project" title="New Project">
              <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
              <span>New Project</span>
            </button>
          </div>
        </div>

        <!-- Live Scrubber Inspector Dock (Human-Grade Linear Standard) -->
        <div class="roadmap-scrubber-dock" id="roadmap-scrubber-dock">
          <!-- Populated dynamically by updateScrubberUI -->
        </div>

        <!-- Sticky Gantt Table Container -->
        <div class="roadmap-scroll-wrapper" id="roadmap-scroll-wrapper">
          <div class="roadmap-timeline-table" style="min-width: ${minTableWidth}px;">
            <!-- Quarters Row -->
            <div class="roadmap-header-row quarter-row">
              <div class="roadmap-sticky-corner">
                <span>Projects</span>
              </div>
              <div class="roadmap-timeline-quarters">
                ${quartersHtml}
              </div>
            </div>

            <!-- Months Row with Today Marker & Draggable Scrubber -->
            <div class="roadmap-header-row month-row">
              <div class="roadmap-sticky-corner-sub">
                <span>${filteredProjects.length} ${filteredProjects.length === 1 ? 'project' : 'projects'}</span>
              </div>
              <div class="roadmap-timeline-months" id="roadmap-timeline-months" style="position: relative;">
                ${monthsHtml}
                ${showTodayLine ? `
                  <div class="roadmap-today-reference-line" style="left: ${todayLeftPct}%;" title="Σήμερα: ${formatShortDate(new Date())}"></div>
                ` : ''}
                <div class="roadmap-scrubber-line" id="roadmap-scrubber-line" style="left: ${currentScrubberPct}%;">
                  <div class="roadmap-scrubber-handle" id="roadmap-scrubber-handle" title="Σύρετε για έλεγχο ημερομηνίας (Διπλό κλικ: Επαναφορά στο Σήμερα)">
                    <div class="roadmap-scrubber-dot"></div>
                    <span class="roadmap-scrubber-pill" id="roadmap-scrubber-pill"></span>
                  </div>
                </div>
              </div>
            </div>

            <!-- Project Gantt Rows -->
            <div class="roadmap-body">
              ${rowsHtml}
            </div>
          </div>
        </div>
      </div>
    `;
  }

  function attachRoadmapsListeners() {
    // 1. Status Filter Buttons
    document.querySelectorAll('[data-roadmap-status]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const target = btn.getAttribute('data-roadmap-status');
        state.filters.roadmapStatus = target;
        hapticFeedback();
        renderDetailPane();
      });
    });

    // Helper to calculate Today and quarter horizontal offset dynamically
    const getRoadmapTodayOffset = (wrapper) => {
      if (!wrapper) return 0;
      const isMobile = window.innerWidth <= 768 || document.body.classList.contains('device-mobile-preview');
      const headerLeft = document.querySelector('.roadmap-header-left');
      const stickyWidth = headerLeft ? headerLeft.getBoundingClientRect().width : (isMobile ? 160 : 300);
      const viewportWidth = wrapper.clientWidth || window.innerWidth;
      const visibleTimelineWidth = Math.max(200, viewportWidth - stickyWidth);

      // Determine target Today percentage
      const bounds = state.roadmapTimelineBounds;
      let targetPct = (bounds && typeof bounds.todayLeftPct === 'number' && bounds.showTodayLine)
        ? bounds.todayLeftPct
        : null;

      if (targetPct === null) {
        const todayLine = wrapper.querySelector('.roadmap-today-reference-line') || wrapper.querySelector('.roadmap-scrubber-line');
        if (todayLine && todayLine.style.left) {
          targetPct = parseFloat(todayLine.style.left);
        }
      }

      if (typeof targetPct !== 'number' || isNaN(targetPct) || targetPct < 0) {
        return 0;
      }

      const monthsContainer = document.getElementById('roadmap-timeline-months');
      const totalTimelineWidth = monthsContainer ? monthsContainer.scrollWidth : Math.max(400, wrapper.scrollWidth - stickyWidth);

      const targetPixelX = totalTimelineWidth * (targetPct / 100);
      // Center the Today line comfortably in the visible timeline area
      const centeredOffset = Math.max(0, Math.round(targetPixelX - (visibleTimelineWidth / 2)));
      return centeredOffset;
    };

    const getRoadmapQuarterOffset = (wrapper, q) => {
      if (!wrapper) return 0;
      const isMobile = window.innerWidth <= 768 || document.body.classList.contains('device-mobile-preview');
      const stickyWidth = isMobile ? 160 : 300;
      const totalWidth = wrapper.scrollWidth || (isMobile ? 800 : 1450);
      const timelineWidth = Math.max(400, totalWidth - stickyWidth);

      const quarterSelect = document.getElementById('roadmap-quarter-select');
      const options = quarterSelect ? Array.from(quarterSelect.options).map(o => o.value).filter(v => v !== 'all') : [];
      if (!q || q === 'all') {
        return getRoadmapTodayOffset(wrapper);
      }
      const qIdx = options.indexOf(q);
      if (qIdx >= 0 && options.length > 0) {
        return Math.max(0, Math.round(timelineWidth * (qIdx / options.length)));
      }
      return getRoadmapTodayOffset(wrapper);
    };

    // 2. Quarter Range Select
    const quarterSelect = document.getElementById('roadmap-quarter-select');
    quarterSelect?.addEventListener('change', (e) => {
      state.filters.roadmapQuarter = e.target.value;
      const scrollWrapper = document.getElementById('roadmap-scroll-wrapper');
      if (scrollWrapper) {
        const targetOffset = getRoadmapQuarterOffset(scrollWrapper, e.target.value);
        state.roadmapScrollLeft = targetOffset;
        scrollWrapper.scrollTo({ left: targetOffset, behavior: 'smooth' });
      }
    });

    // 3. Search Filter
    const searchInput = document.getElementById('roadmap-search-input');
    searchInput?.addEventListener('input', (e) => {
      state.filters.roadmapSearch = e.target.value;
      renderDetailPane();
      const newSearchInput = document.getElementById('roadmap-search-input');
      if (newSearchInput) {
        newSearchInput.focus();
        newSearchInput.setSelectionRange(newSearchInput.value.length, newSearchInput.value.length);
      }
    });

    // 4. Action Buttons
    document.getElementById('btn-roadmap-add-milestone')?.addEventListener('click', () => {
      openRoadmapModal(null, true);
    });

    document.getElementById('btn-roadmap-add-project')?.addEventListener('click', () => {
      openNewProjectModal();
    });

    // 5. Open Project Navigation
    document.querySelectorAll('[data-open-project]').forEach((el) => {
      el.addEventListener('click', (e) => {
        if (e.target.closest('.roadmap-milestone')) return;
        const fullName = el.getAttribute('data-open-project');
        if (fullName) {
          selectProject(fullName);
        }
      });
    });

    // 6. Edit Project Dates & Milestones Button
    document.querySelectorAll('.btn-edit-roadmap-project').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const fullName = btn.getAttribute('data-project-fullname');
        openRoadmapModal(fullName, false);
      });
    });

    // 7. Milestone Diamond Click: Toggle completed
    document.querySelectorAll('.roadmap-milestone').forEach((mEl) => {
      mEl.addEventListener('click', (e) => {
        e.stopPropagation();
        const milestoneId = mEl.getAttribute('data-milestone-id');
        const projectFullName = mEl.getAttribute('data-project-fullname');
        const proj = state.projects.find((p) => p.fullName === projectFullName);
        if (!proj || !Array.isArray(proj.milestones)) return;

        const m = proj.milestones.find((item) => item.id === milestoneId);
        if (m) {
          m.completed = !m.completed;
          proj.updatedAt = new Date().toISOString();
          saveLocalState();
          hapticFeedback();
          triggerAutoSync();
          showToast(`Milestone "${m.title}" marked as ${m.completed ? 'completed' : 'pending'}`);
          renderDetailPane();
        }
      });
    });

    // Auto-scroll so Today is immediately centered in view on refresh & navigation
    const scrollWrapper = document.getElementById('roadmap-scroll-wrapper');
    if (scrollWrapper) {
      const qVal = state.filters.roadmapQuarter || 'all';
      let hasUserScrolled = false;

      // Always center on Today on initial load / refresh or when viewing full timeline ('all')
      const initialTarget = (qVal === 'all' || typeof state.roadmapScrollLeft !== 'number')
        ? getRoadmapTodayOffset(scrollWrapper)
        : state.roadmapScrollLeft;

      // Save user manual scroll position
      scrollWrapper.addEventListener('scroll', () => {
        hasUserScrolled = true;
        state.roadmapScrollLeft = scrollWrapper.scrollLeft;
      }, { passive: true });

      // Apply initial positioning immediately & across reflow cycles
      scrollWrapper.scrollLeft = initialTarget;
      requestAnimationFrame(() => {
        if (scrollWrapper && !hasUserScrolled) scrollWrapper.scrollLeft = initialTarget;
      });
      setTimeout(() => {
        if (scrollWrapper && !hasUserScrolled) scrollWrapper.scrollLeft = initialTarget;
      }, 50);
      setTimeout(() => {
        if (scrollWrapper && !hasUserScrolled) scrollWrapper.scrollLeft = initialTarget;
      }, 150);
      setTimeout(() => {
        if (scrollWrapper && !hasUserScrolled) scrollWrapper.scrollLeft = initialTarget;
      }, 350);
    }

    // --- 8. Draggable Timeline Scrubber & Contextual Milestone HUD Engine ---
    const bounds = state.roadmapTimelineBounds;
    const timelineStartMs = bounds ? bounds.timelineStartMs : Date.now();
    const timelineDurationMs = bounds ? bounds.timelineDurationMs : 86400000;
    const todayMs = bounds ? bounds.todayMs : Date.now();
    const showTodayLine = bounds ? bounds.showTodayLine : false;
    const todayLeftPct = bounds ? bounds.todayLeftPct : 50;
    const monthNames = bounds ? bounds.monthNames : ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const projectDateInfo = bounds ? bounds.projectDateInfo : new Map();
    const accessibleProjects = bounds ? bounds.accessibleProjects : getAccessibleProjects();

    const greekMonthNames = [
      'Ιανουαρίου', 'Φεβρουαρίου', 'Μαρτίου', 'Απριλίου', 'Μαΐου', 'Ιουνίου',
      'Ιουλίου', 'Αυγούστου', 'Σεπτεμβρίου', 'Οκτωβρίου', 'Νοεμβρίου', 'Δεκεμβρίου'
    ];
    const greekMonthShortNames = [
      'Ιαν', 'Φεβ', 'Μαρ', 'Απρ', 'Μαΐ', 'Ιουν',
      'Ιουλ', 'Αυγ', 'Σεπ', 'Οκτ', 'Νοε', 'Δεκ'
    ];

    const monthsContainer = document.getElementById('roadmap-timeline-months');
    const scrubberLine = document.getElementById('roadmap-scrubber-line');
    const scrubberHandle = document.getElementById('roadmap-scrubber-handle');
    const scrubberPill = document.getElementById('roadmap-scrubber-pill');
    const scrubberDock = document.getElementById('roadmap-scrubber-dock');
    const rowScrubberLines = document.querySelectorAll('.roadmap-row-scrubber-line');
    const projectBars = document.querySelectorAll('.roadmap-project-bar');

    let isDraggingScrubber = false;

    const updateScrubberUI = (pct) => {
      const scrubMs = timelineStartMs + (pct / 100) * timelineDurationMs;
      const scrubDate = new Date(scrubMs);
      const isAroundToday = Math.abs(scrubMs - todayMs) < 86400000;
      const fullDateStr = `${scrubDate.getDate()} ${greekMonthNames[scrubDate.getMonth()]} ${scrubDate.getFullYear()}`;
      const shortDateStr = `${scrubDate.getDate()} ${greekMonthShortNames[scrubDate.getMonth()]}`;

      // 1. Update compact scrubber needle pill in header row (zero row obstruction)
      if (scrubberPill) {
        scrubberPill.innerHTML = `<span>${shortDateStr}</span>`;
      }

      // 2. Real-time active timeline intersection highlight on project bars
      projectBars.forEach((bar) => {
        const pFull = bar.getAttribute('data-project-full-name') || bar.getAttribute('data-focus-project');
        if (!pFull) return;
        const eff = projectDateInfo.get(pFull) || (accessibleProjects.find((p) => p.fullName === pFull) ? getProjectEffectiveRoadmapDates(accessibleProjects.find((p) => p.fullName === pFull)) : null);
        if (eff) {
          const isIntersecting = scrubMs >= eff.startMs && (eff.isOngoing || scrubMs <= eff.endMs);
          if (isIntersecting) {
            bar.classList.add('is-timeline-active');
          } else {
            bar.classList.remove('is-timeline-active');
          }
        }
      });

      // 3. Update Live Scrubber Inspector Dock (Linear Pro Standard docked cleanly above Gantt chart)
      if (!scrubberDock) return;

      const activeProjectFullName = state.roadmapFocusedProjectFullName;
      const focusedProj = activeProjectFullName ? accessibleProjects.find((p) => p.fullName === activeProjectFullName) : null;

      let dockHtml = '';

      if (focusedProj) {
        // Focused Project Dock Layout
        const eff = projectDateInfo.get(focusedProj.fullName) || getProjectEffectiveRoadmapDates(focusedProj);
        const iconSvg = focusedProj.isLocal
          ? `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 17 10 11 4 5"></polyline><line x1="12" y1="19" x2="20" y2="19"></line></svg>`
          : `<svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>`;

        let statusText = '';
        let statusClass = 'in-progress';
        let progressVal = eff.progressPct || 0;

        if (scrubMs < eff.startMs) {
          statusText = 'Δεν ξεκίνησε';
          statusClass = 'not-started';
        } else if (eff.status === 'completed' && scrubMs >= eff.endMs) {
          statusText = 'Ολοκληρωμένο';
          statusClass = 'completed';
          progressVal = 100;
        } else {
          statusText = 'Σε εξέλιξη';
          statusClass = 'in-progress';
        }

        let nearbyMilestone = null;
        if (Array.isArray(focusedProj.milestones)) {
          nearbyMilestone = focusedProj.milestones.find((m) => {
            const mMs = new Date(m.date).getTime();
            return !isNaN(mMs) && Math.abs(mMs - scrubMs) <= 6 * 86400000;
          });
        }

        dockHtml = `
          <div class="dock-left-group">
            <span class="dock-date-badge">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect><line x1="16" y1="2" x2="16" y2="6"></line><line x1="8" y1="2" x2="8" y2="6"></line><line x1="3" y1="10" x2="21" y2="10"></line></svg>
              <span>${fullDateStr}</span>
            </span>
            ${isAroundToday ? '<span class="dock-badge-today">ΣΗΜΕΡΑ</span>' : ''}
          </div>

          <div class="dock-center-group">
            <div class="dock-focus-pill">
              ${iconSvg}
              <span>${escapeHtml(focusedProj.name)}</span>
            </div>
            <span class="dock-status-pill ${statusClass}">${statusText}</span>
            <span class="dock-metric-text">
              ${eff.activeScope > 0 ? `${eff.completedCount}/${eff.activeScope} tasks (${progressVal}%)` : (focusedProj.isArchived ? 'Archived' : '0 tasks')}
            </span>
            <div class="dock-progress-track">
              <div class="dock-progress-fill ${statusClass === 'completed' ? 'is-complete' : ''}" style="width: ${progressVal}%;"></div>
            </div>
            ${nearbyMilestone ? `
              <span class="dock-milestone-alert">
                🎯 ${escapeHtml(nearbyMilestone.title)} (${formatShortDate(nearbyMilestone.date)})
              </span>
            ` : ''}
            <span class="dock-metric-text" style="opacity: 0.85;">
              📅 Παράδοση: <strong>${eff.isOngoing ? 'Συνεχές' : formatShortDate(eff.targetDate)}</strong>
            </span>
          </div>

          <div class="dock-right-group">
            <button type="button" class="dock-btn dock-btn-clear" id="btn-dock-clear-focus">
              ✕ Όλα τα έργα
            </button>
            <button type="button" class="dock-btn dock-btn-open" data-open-project-tasks="${escapeHtml(focusedProj.fullName)}">
              Άνοιγμα Εργασιών ↗
            </button>
          </div>
        `;
      } else {
        // Global Overview Dock Layout
        const activeProjectsAtDate = accessibleProjects.filter((p) => {
          const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
          return scrubMs >= eff.startMs && (eff.isOngoing || scrubMs <= eff.endMs);
        });

        let nearbyMilestone = null;
        for (const p of accessibleProjects) {
          if (Array.isArray(p.milestones)) {
            const m = p.milestones.find((item) => {
              const mMs = new Date(item.date).getTime();
              return !isNaN(mMs) && Math.abs(mMs - scrubMs) <= 5 * 86400000;
            });
            if (m) {
              nearbyMilestone = { milestone: m, projectName: p.name };
              break;
            }
          }
        }

        dockHtml = `
          <div class="dock-left-group">
            <span class="dock-date-badge">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect><line x1="16" y1="2" x2="16" y2="6"></line><line x1="8" y1="2" x2="8" y2="6"></line><line x1="3" y1="10" x2="21" y2="10"></line></svg>
              <span>${fullDateStr}</span>
            </span>
            ${isAroundToday ? '<span class="dock-badge-today">ΣΗΜΕΡΑ</span>' : ''}
          </div>

          <div class="dock-center-group">
            <span class="dock-metric-text" style="color: #ffffff; font-weight: 600;">
              ⚡ <strong>${activeProjectsAtDate.length}</strong> ενεργά έργα:
            </span>
            ${activeProjectsAtDate.length > 0 ? `
              <div class="dock-chips-wrap">
                ${activeProjectsAtDate.map((p) => `
                  <button type="button" class="dock-chip-btn" data-dock-focus-project="${escapeHtml(p.fullName)}" title="Κάντε κλικ για εστίαση στο ${escapeHtml(p.name)}">
                    ${escapeHtml(p.name)}
                  </button>
                `).join('')}
              </div>
            ` : `
              <span class="dock-metric-text" style="color: var(--text-muted); font-style: italic;">
                ⚪ Κανένα έργο δεν βρισκόταν σε ενεργή εξέλιξη.
              </span>
            `}
            ${nearbyMilestone ? `
              <span class="dock-milestone-alert">
                🎯 ${escapeHtml(nearbyMilestone.milestone.title)} (${escapeHtml(nearbyMilestone.projectName)})
              </span>
            ` : ''}
          </div>

          <div class="dock-right-group">
            <button type="button" class="dock-btn dock-btn-clear" id="btn-dock-jump-today" title="Κύλιση & επαναφορά στο Σήμερα">
              🎯 Σήμερα
            </button>
            <span class="dock-metric-text" style="color: var(--text-muted);">
              👥 Σύνολο: ${accessibleProjects.length} έργα
            </span>
          </div>
        `;
      }

      scrubberDock.innerHTML = dockHtml;

      // Attach Dock internal button listeners
      scrubberDock.querySelector('#btn-dock-jump-today')?.addEventListener('click', (e) => {
        e.stopPropagation();
        const bounds = state.roadmapTimelineBounds;
        const targetPct = (bounds && typeof bounds.todayLeftPct === 'number' && bounds.showTodayLine) ? bounds.todayLeftPct : 50;
        setScrubberPosition(targetPct, true);
        if (scrollWrapper) {
          const targetOffset = getRoadmapTodayOffset(scrollWrapper);
          state.roadmapScrollLeft = targetOffset;
          scrollWrapper.scrollTo({ left: targetOffset, behavior: 'smooth' });
        }
        hapticFeedback();
        showToast('Επαναφορά στο Σήμερα');
      });

      scrubberDock.querySelector('#btn-dock-clear-focus')?.addEventListener('click', (e) => {
        e.stopPropagation();
        state.roadmapFocusedProjectFullName = null;
        hapticFeedback();
        renderDetailPane();
      });

      scrubberDock.querySelectorAll('[data-dock-focus-project]').forEach((btn) => {
        btn.addEventListener('click', (e) => {
          e.stopPropagation();
          const targetFull = btn.getAttribute('data-dock-focus-project');
          if (targetFull) {
            state.roadmapFocusedProjectFullName = targetFull;
            hapticFeedback();
            renderDetailPane();
          }
        });
      });

      scrubberDock.querySelectorAll('[data-open-project-tasks]').forEach((btn) => {
        btn.addEventListener('click', (e) => {
          e.stopPropagation();
          const targetFull = btn.getAttribute('data-open-project-tasks');
          if (targetFull) {
            selectProject(targetFull);
          }
        });
      });
    };

    const setScrubberPosition = (pct, updateState = true) => {
      const clamped = Math.max(0, Math.min(100, pct));
      if (scrubberLine) scrubberLine.style.left = `${clamped}%`;
      rowScrubberLines.forEach((line) => {
        line.style.left = `${clamped}%`;
      });
      if (updateState) {
        state.roadmapScrubberPct = clamped;
      }
      updateScrubberUI(clamped);
    };

    const initialScrubberPct = typeof state.roadmapScrubberPct === 'number'
      ? Math.max(0, Math.min(100, state.roadmapScrubberPct))
      : (showTodayLine ? todayLeftPct : 50);
    updateScrubberUI(initialScrubberPct);

    // Pointer Drag Physics on Handle with Edge Auto-Scrolling & Magnetic Edge Snapping (v2.3.38)
    if (scrubberHandle && monthsContainer) {
      let autoScrollAnimId = null;
      let lastClientX = 0;
      let lastSnappedTarget = null;
      const EDGE_ZONE = 75; // px from visible edge to trigger auto-scroll
      const MAX_SCROLL_SPEED = 22; // max scroll pixels per frame
      const SNAP_THRESHOLD_PX = 14; // magnetic snap distance in pixels

      const applyMagneticSnap = (rawPct, timelinePxWidth) => {
        if (!timelinePxWidth || timelinePxWidth <= 0) return rawPct;
        const snapThresholdPct = (SNAP_THRESHOLD_PX / timelinePxWidth) * 100;

        // Gather magnetic snap targets
        const snapTargets = [];

        // 1. Today line target
        const bounds = state.roadmapTimelineBounds;
        if (bounds && bounds.showTodayLine && typeof bounds.todayLeftPct === 'number') {
          snapTargets.push({
            pct: bounds.todayLeftPct,
            type: 'today',
            label: 'Σήμερα'
          });
        }

        // 2. Project rectangle boundaries:
        // If a project is selected/focused, snap strictly to that project's edges;
        // otherwise, snap to the closest edge across all accessible projects.
        const focusedFullName = state.roadmapFocusedProjectFullName;
        const candidateProjects = focusedFullName
          ? accessibleProjects.filter((p) => p.fullName === focusedFullName)
          : accessibleProjects;

        candidateProjects.forEach((p) => {
          const eff = projectDateInfo.get(p.fullName) || getProjectEffectiveRoadmapDates(p);
          if (!eff) return;

          // Start edge of rectangle
          const startPct = ((eff.startMs - timelineStartMs) / timelineDurationMs) * 100;
          if (startPct >= 0 && startPct <= 100) {
            snapTargets.push({
              pct: startPct,
              type: 'start',
              project: p,
              label: `${p.name} (Έναρξη)`
            });
          }

          // End edge of rectangle (targetDate or completion)
          if (!eff.isOngoing || eff.status === 'completed') {
            const endPct = ((eff.endMs - timelineStartMs) / timelineDurationMs) * 100;
            if (endPct >= 0 && endPct <= 100) {
              snapTargets.push({
                pct: endPct,
                type: 'end',
                project: p,
                label: `${p.name} (Παράδοση)`
              });
            }
          }

          // Milestones
          if (Array.isArray(p.milestones)) {
            p.milestones.forEach((m) => {
              const mMs = new Date(m.date).getTime();
              if (!isNaN(mMs) && mMs >= timelineStartMs && mMs <= timelineEndMs) {
                const mPct = ((mMs - timelineStartMs) / timelineDurationMs) * 100;
                snapTargets.push({
                  pct: mPct,
                  type: 'milestone',
                  project: p,
                  label: `${p.name}: ${m.title}`
                });
              }
            });
          }
        });

        // 3. Find closest target within snap threshold
        let closestTarget = null;
        let minDiff = Infinity;

        for (const target of snapTargets) {
          const diff = Math.abs(rawPct - target.pct);
          if (diff <= snapThresholdPct && diff < minDiff) {
            minDiff = diff;
            closestTarget = target;
          }
        }

        // 4. Snap or smoothly release
        if (closestTarget) {
          if (lastSnappedTarget !== closestTarget.pct) {
            lastSnappedTarget = closestTarget.pct;
            hapticFeedback();
            scrubberHandle.classList.add('snapped');
          }
          return closestTarget.pct;
        } else {
          if (lastSnappedTarget !== null) {
            lastSnappedTarget = null;
            scrubberHandle.classList.remove('snapped');
          }
          return rawPct;
        }
      };

      const startAutoScroll = () => {
        if (autoScrollAnimId) return;

        const autoScrollStep = () => {
          if (!isDraggingScrubber) {
            stopAutoScroll();
            return;
          }

          if (scrollWrapper && monthsContainer) {
            const wrapperRect = scrollWrapper.getBoundingClientRect();
            const headerLeft = document.querySelector('.roadmap-header-left');
            const leftColWidth = headerLeft ? headerLeft.getBoundingClientRect().width : (window.innerWidth < 768 ? 160 : 300);
            const visibleLeft = wrapperRect.left + leftColWidth;
            const visibleRight = wrapperRect.right;

            let scrollDelta = 0;

            if (lastClientX > visibleRight - EDGE_ZONE) {
              // Pushing toward or past right edge -> auto-scroll right
              const dist = Math.max(0, lastClientX - (visibleRight - EDGE_ZONE));
              const intensity = Math.min(2.0, (dist / EDGE_ZONE) + 0.25);
              scrollDelta = MAX_SCROLL_SPEED * intensity;
            } else if (lastClientX < visibleLeft + EDGE_ZONE) {
              // Pushing toward or past left edge -> auto-scroll left
              const dist = Math.max(0, (visibleLeft + EDGE_ZONE) - lastClientX);
              const intensity = Math.min(2.0, (dist / EDGE_ZONE) + 0.25);
              scrollDelta = -MAX_SCROLL_SPEED * intensity;
            }

            if (scrollDelta !== 0) {
              scrollWrapper.scrollLeft += scrollDelta;
              state.roadmapScrollLeft = scrollWrapper.scrollLeft;

              // As container rolls, recalculate scrubber position with magnetic snap
              const monthsRect = monthsContainer.getBoundingClientRect();
              if (monthsRect.width > 0) {
                const rawPct = ((lastClientX - monthsRect.left) / monthsRect.width) * 100;
                const snappedPct = applyMagneticSnap(rawPct, monthsRect.width);
                setScrubberPosition(snappedPct, true);
              }
            }
          }

          autoScrollAnimId = requestAnimationFrame(autoScrollStep);
        };

        autoScrollAnimId = requestAnimationFrame(autoScrollStep);
      };

      const stopAutoScroll = () => {
        if (autoScrollAnimId) {
          cancelAnimationFrame(autoScrollAnimId);
          autoScrollAnimId = null;
        }
      };

      const handlePointerMove = (e) => {
        if (!isDraggingScrubber) return;
        lastClientX = e.clientX;
        const rect = monthsContainer.getBoundingClientRect();
        if (rect.width <= 0) return;
        const rawPct = ((lastClientX - rect.left) / rect.width) * 100;
        const snappedPct = applyMagneticSnap(rawPct, rect.width);
        setScrubberPosition(snappedPct, true);
      };

      const handlePointerUp = (e) => {
        if (!isDraggingScrubber) return;
        isDraggingScrubber = false;
        scrubberHandle.classList.remove('dragging', 'snapped');
        lastSnappedTarget = null;
        stopAutoScroll();
        if (e && e.pointerId) {
          try { scrubberHandle.releasePointerCapture(e.pointerId); } catch (err) {}
        }
      };

      scrubberHandle.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        e.stopPropagation();
        isDraggingScrubber = true;
        lastClientX = e.clientX;
        scrubberHandle.classList.add('dragging');
        try { scrubberHandle.setPointerCapture(e.pointerId); } catch (err) {}
        startAutoScroll();
        hapticFeedback();
      });

      scrubberHandle.addEventListener('pointermove', handlePointerMove);
      scrubberHandle.addEventListener('pointerup', handlePointerUp);
      scrubberHandle.addEventListener('pointercancel', handlePointerUp);

      window.addEventListener('pointerup', () => {
        if (isDraggingScrubber) handlePointerUp();
      });
      window.addEventListener('pointercancel', () => {
        if (isDraggingScrubber) handlePointerUp();
      });

      // Double-click to reset to Today
      scrubberHandle.addEventListener('dblclick', (e) => {
        e.preventDefault();
        e.stopPropagation();
        const bounds = state.roadmapTimelineBounds;
        const targetPct = (bounds && typeof bounds.todayLeftPct === 'number' && bounds.showTodayLine) ? bounds.todayLeftPct : 50;
        setScrubberPosition(targetPct, true);
        if (scrollWrapper) {
          const targetOffset = getRoadmapTodayOffset(scrollWrapper);
          state.roadmapScrollLeft = targetOffset;
          scrollWrapper.scrollTo({ left: targetOffset, behavior: 'smooth' });
        }
        hapticFeedback();
        showToast('Επαναφορά στο Σήμερα');
      });
    }

    // Click anywhere on months header row to snap scrubber
    if (monthsContainer) {
      monthsContainer.addEventListener('click', (e) => {
        if (e.target.closest('#roadmap-scrubber-handle')) return;
        const rect = monthsContainer.getBoundingClientRect();
        if (rect.width <= 0) return;
        const clientX = e.clientX;
        const pct = ((clientX - rect.left) / rect.width) * 100;
        setScrubberPosition(pct, true);
        hapticFeedback();
      });
    }

    // 9. Project Row Selection / Focus Toggling
    const toggleProjectFocus = (fullName) => {
      if (!fullName) return;
      if (state.roadmapFocusedProjectFullName === fullName) {
        state.roadmapFocusedProjectFullName = null;
      } else {
        state.roadmapFocusedProjectFullName = fullName;
      }
      hapticFeedback();
      renderDetailPane();
    };

    document.querySelectorAll('[data-select-project-row], [data-focus-project]').forEach((el) => {
      el.addEventListener('click', (e) => {
        if (e.target.closest('.roadmap-milestone') || e.target.closest('.btn-edit-roadmap-project') || e.target.closest('[data-open-project-tasks]')) {
          return;
        }
        e.stopPropagation();
        const row = el.closest('.roadmap-row');
        const fullName = el.getAttribute('data-focus-project') || (row ? row.getAttribute('data-project-fullname') : null);
        toggleProjectFocus(fullName);
      });
    });

    // 10. Open Project Tasks Action
    document.querySelectorAll('[data-open-project-tasks]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const fullName = btn.getAttribute('data-open-project-tasks');
        if (fullName) {
          selectProject(fullName);
        }
      });
    });

    // 11. Clear Focus Pill Button
    document.getElementById('btn-clear-roadmap-focus')?.addEventListener('click', (e) => {
      e.stopPropagation();
      state.roadmapFocusedProjectFullName = null;
      hapticFeedback();
      renderDetailPane();
    });
  }

  // --- Roadmap Modal Helpers (Dates & Milestones) ---
  function openRoadmapModal(projectFullName, isNewMilestone) {
    const modal = document.getElementById('roadmap-edit-modal');
    if (!modal) return;

    const projectSelect = document.getElementById('roadmap-project-select');
    const startDateInput = document.getElementById('roadmap-start-date');
    const targetDateInput = document.getElementById('roadmap-target-date');
    const statusSelect = document.getElementById('roadmap-status-select');

    if (projectSelect) {
      const accessibleProjects = getAccessibleProjects();
      projectSelect.innerHTML = accessibleProjects
        .map((p) => `<option value="${escapeHtml(p.fullName)}">${escapeHtml(p.name)} (${p.isLocal ? 'Local' : 'GitHub'})</option>`)
        .join('');

      const targetProjectFullName = projectFullName || (accessibleProjects[0] ? accessibleProjects[0].fullName : '');
      projectSelect.value = targetProjectFullName;

      const proj = accessibleProjects.find((p) => p.fullName === targetProjectFullName);
      if (proj) {
        const eff = getProjectEffectiveRoadmapDates(proj);
        if (startDateInput) startDateInput.value = eff.startDate;
        if (targetDateInput) targetDateInput.value = eff.targetDate;
        if (statusSelect) statusSelect.value = eff.status;
        renderRoadmapModalMilestones(proj.milestones || []);
      }
    }

    if (isNewMilestone) {
      addRoadmapModalMilestoneRow();
    }

    modal.classList.add('visible');
  }

  function closeRoadmapModal() {
    const modal = document.getElementById('roadmap-edit-modal');
    if (modal) modal.classList.remove('visible');
  }

  function renderRoadmapModalMilestones(milestones) {
    const container = document.getElementById('roadmap-milestones-list');
    if (!container) return;

    if (!milestones || milestones.length === 0) {
      container.innerHTML = `<div style="font-size: 12px; color: var(--text-muted); padding: 8px 0;">No milestones yet. Click "+ Add Milestone" above.</div>`;
      return;
    }

    container.innerHTML = milestones
      .map((m, idx) => `
        <div class="roadmap-milestone-edit-item" data-milestone-index="${idx}" data-milestone-id="${escapeHtml(m.id || '')}" data-is-github="${m.isGitHub ? 'true' : 'false'}" data-is-release="${m.isRelease ? 'true' : 'false'}">
          <input type="checkbox" class="milestone-edit-completed" ${m.completed ? 'checked' : ''} title="Mark as completed">
          <input type="text" class="milestone-edit-title" value="${escapeHtml(m.title)}" placeholder="Milestone name..." required>
          <input type="date" class="milestone-edit-date" value="${m.date || new Date().toISOString().slice(0, 10)}" required>
          ${m.isGitHub ? `<span style="font-size: 10px; color: var(--text-muted); padding: 2px 4px; background: rgba(255,255,255,0.06); border-radius: 4px;">${m.isRelease ? 'Release' : 'GitHub'}</span>` : ''}
          <button type="button" class="roadmap-milestone-del-btn" title="Delete milestone">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"></polyline><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path></svg>
          </button>
        </div>
      `)
      .join('');

    container.querySelectorAll('.roadmap-milestone-del-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        btn.closest('.roadmap-milestone-edit-item')?.remove();
        if (container.children.length === 0) {
          container.innerHTML = `<div style="font-size: 12px; color: var(--text-muted); padding: 8px 0;">No milestones yet. Click "+ Add Milestone" above.</div>`;
        }
      });
    });
  }

  function addRoadmapModalMilestoneRow() {
    const container = document.getElementById('roadmap-milestones-list');
    if (!container) return;

    if (container.children.length === 1 && !container.querySelector('.roadmap-milestone-edit-item')) {
      container.innerHTML = '';
    }

    const row = document.createElement('div');
    row.className = 'roadmap-milestone-edit-item';
    row.innerHTML = `
      <input type="checkbox" class="milestone-edit-completed" title="Mark as completed">
      <input type="text" class="milestone-edit-title" placeholder="e.g. Critical Delivery..." required>
      <input type="date" class="milestone-edit-date" value="${new Date().toISOString().slice(0, 10)}" required>
      <button type="button" class="roadmap-milestone-del-btn" title="Delete milestone">
        <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"></polyline><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path></svg>
      </button>
    `;

    row.querySelector('.roadmap-milestone-del-btn')?.addEventListener('click', () => {
      row.remove();
      if (container.children.length === 0) {
        container.innerHTML = `<div style="font-size: 12px; color: var(--text-muted); padding: 8px 0;">No milestones yet. Click "+ Add Milestone" above.</div>`;
      }
    });

    container.appendChild(row);
    row.querySelector('.milestone-edit-title')?.focus();
  }

  // =====================================================================
  // LINEAR CYCLES & 2-WEEK SPRINTS ENGINE (linear.app Standard)
  // =====================================================================

  function renderCyclesContent() {
    const activeTab = (state.sidebarSelection && state.sidebarSelection.activeCycleTab) || 'current';
    const currentCycle = getCurrentCycle();
    const upcomingCycles = getUpcomingCycles();
    const previousCycles = getPreviousCycles();

    return `
      <div class="cycles-view-container">
        <!-- 1. Linear Segmented Tab Bar (Chronological Order: Previous -> Current -> Upcoming) -->
        <div class="cycles-tabs-header">
          <div class="linear-segmented-control" role="tablist">
            <button type="button" class="segmented-btn ${activeTab === 'previous' ? 'active' : ''}" data-cycle-tab="previous" role="tab" aria-selected="${activeTab === 'previous'}">
              <span>Previous (Προηγούμενος)</span>
              <span class="segmented-badge">${previousCycles.length}</span>
            </button>
            <button type="button" class="segmented-btn ${activeTab === 'current' ? 'active' : ''}" data-cycle-tab="current" role="tab" aria-selected="${activeTab === 'current'}">
              ${currentCycle ? '<span class="tab-status-dot active"></span>' : ''}
              <span>Current Cycle (Τρέχων)</span>
              ${currentCycle ? `<span class="segmented-badge">${escapeHtml(currentCycle.name)}</span>` : '<span class="segmented-badge">0</span>'}
            </button>
            <button type="button" class="segmented-btn ${activeTab === 'upcoming' ? 'active' : ''}" data-cycle-tab="upcoming" role="tab" aria-selected="${activeTab === 'upcoming'}">
              <span>Upcoming (Επόμενος)</span>
              <span class="segmented-badge">${upcomingCycles.length}</span>
            </button>
          </div>

          <div style="display: flex; align-items: center; gap: 8px;">
            <button type="button" class="apple-btn apple-btn-secondary" id="btn-create-cycle-action" title="Define New 2-Week Cycle">
              <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
              <span>New Cycle</span>
            </button>
          </div>
        </div>

        <!-- 2. Dynamic Tab Content -->
        <div class="cycles-tab-body">
          ${activeTab === 'current' ? renderCurrentCycleTab(currentCycle) : ''}
          ${activeTab === 'upcoming' ? renderUpcomingCyclesTab(upcomingCycles) : ''}
          ${activeTab === 'previous' ? renderPreviousCyclesTab(previousCycles) : ''}
        </div>
      </div>
    `;
  }

  function renderCurrentCycleTab(currentCycle) {
    if (!currentCycle) {
      return `
        <div class="empty-state-box" style="padding: 48px 20px; text-align: center;">
          <div class="empty-state-icon" style="margin-bottom: 12px;">
            <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="var(--text-secondary)" stroke-width="1.5"><circle cx="12" cy="12" r="10" stroke-dasharray="5 3"></circle><polyline points="12 6 12 12 16 14"></polyline></svg>
          </div>
          <h4 class="apple-title" style="font-size: 16px; margin: 0 0 6px 0;">Δεν υπάρχει ενεργός κύκλος (No Active Cycle)</h4>
          <p class="apple-subtitle" style="font-size: 13px; max-width: 480px; margin: 0 auto 16px auto;">Ο προηγούμενος κύκλος έχει ολοκληρωθεί και αρχειοθετηθεί στο «Previous (Προηγούμενος)». Ξεκινήστε έναν νέο κύκλο 2 εβδομάδων για να μεταφερθούν αυτόματα όσα tasks έμειναν εκκρεμή.</p>
          <button type="button" class="apple-btn" id="btn-empty-create-cycle">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
            <span>Έναρξη Νέου Κύκλου (Create Cycle)</span>
          </button>
        </div>
      `;
    }

    const dateRangeText = formatCycleDateRange(currentCycle.startDate, currentCycle.endDate);
    const stats = getCycleStats(currentCycle.id);
    const cycleTasks = getTasksForCycle(currentCycle.id);
    const rolledOverTasks = cycleTasks.filter((t) => t.rolledOverFrom);

    const completedPercent = stats.total > 0 ? (stats.completed / stats.total) * 100 : 0;
    const inProgressPercent = stats.total > 0 ? (stats.inProgress / stats.total) * 100 : 0;

    const query = (state.filters.cycleSearch || '').trim().toLowerCase();
    const statusFilter = state.filters.cycleStatusFilter || 'all';

    const filteredTasks = cycleTasks.filter((t) => {
      if (statusFilter !== 'all' && t.statusRaw !== statusFilter) return false;
      if (query) {
        const titleMatch = (t.title || '').toLowerCase().includes(query);
        const detailsMatch = (t.taskDetails || '').toLowerCase().includes(query);
        const repoMatch = (t.repoFullName || '').toLowerCase().includes(query);
        if (!titleMatch && !detailsMatch && !repoMatch) return false;
      }
      return true;
    });

    const sortedTasks = [...filteredTasks].sort((a, b) => {
      const order = { inProgress: 0, pending: 1, completed: 2, cancelled: 3 };
      const diff = (order[a.statusRaw] ?? 9) - (order[b.statusRaw] ?? 9);
      if (diff !== 0) return diff;
      return new Date(b.updatedAt || 0) - new Date(a.updatedAt || 0);
    });

    return `
      <!-- Sleek Progress Bar & Burn-Down Hero Card (Linear Apple HIG Standard) -->
      <div class="linear-cycle-card apple-card">
        <div class="cycle-card-hero">
          <div class="cycle-hero-left">
            <div class="cycle-title-row">
              <h3 class="cycle-title">${escapeHtml(currentCycle.name)}: ${escapeHtml(dateRangeText)}</h3>
              <span class="apple-badge badge-green">Current Cycle • Τρέχων</span>
            </div>
            <p class="cycle-subtitle">${escapeHtml(currentCycle.description || '2-week sprint cadence with automatic task rollover')}</p>
          </div>
          <div class="cycle-hero-right">
            <span class="cycle-burndown-summary">
              <strong>${stats.completed}/${stats.total} tasks completed (${stats.percent}%)</strong>
              <span class="stats-separator" style="margin: 0 4px;">•</span>
              <span class="days-remaining">${stats.daysRemaining} days remaining</span>
            </span>
          </div>
        </div>

        <!-- Sleek Multi-segment Progress Bar -->
        <div class="linear-cycle-progress-track" title="${stats.completed} completed, ${stats.inProgress} in progress, ${stats.pending} pending">
          <div class="progress-segment-completed" style="width: ${completedPercent}%;"></div>
          <div class="progress-segment-inprogress" style="width: ${inProgressPercent}%;"></div>
        </div>

        <!-- Burn-down Metrics Row -->
        <div class="cycle-metrics-grid">
          <div class="cycle-metric-chip">
            <div class="metric-top">
              <span class="metric-icon" style="color: var(--apple-green);">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><polyline points="20 6 9 17 4 12"></polyline></svg>
              </span>
              <span class="metric-label">Completed</span>
            </div>
            <span class="metric-val">${stats.completed} <span style="font-size: 11px; font-weight: normal; color: var(--text-muted);">/ ${stats.total}</span></span>
          </div>

          <div class="cycle-metric-chip">
            <div class="metric-top">
              <span class="metric-icon" style="color: var(--accent-blue);">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><circle cx="12" cy="12" r="10"></circle><polygon points="10 8 16 12 10 16 10 8" fill="currentColor"></polygon></svg>
              </span>
              <span class="metric-label">In Progress</span>
            </div>
            <span class="metric-val">${stats.inProgress}</span>
          </div>

          <div class="cycle-metric-chip">
            <div class="metric-top">
              <span class="metric-icon" style="color: var(--apple-orange);">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"></circle><polyline points="12 6 12 12 16 14"></polyline></svg>
              </span>
              <span class="metric-label">Pending</span>
            </div>
            <span class="metric-val">${stats.pending}</span>
          </div>

          <div class="cycle-metric-chip">
            <div class="metric-top">
              <span class="metric-icon" style="color: var(--linear-accent);">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="18" height="18" x="3" y="4" rx="2" ry="2"></rect><line x1="16" y1="2" x2="16" y2="6"></line><line x1="8" y1="2" x2="8" y2="6"></line><line x1="3" y1="10" x2="21" y2="10"></line></svg>
              </span>
              <span class="metric-label">Days Left</span>
            </div>
            <span class="metric-val">${stats.daysRemaining} <span style="font-size: 11px; font-weight: normal; color: var(--text-muted);">days</span></span>
          </div>
        </div>

        ${rolledOverTasks.length > 0 ? `
        <!-- Automatic Rollover Alert Banner -->
        <div class="cycle-rollover-banner">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="1 4 1 10 7 10"></polyline><path d="M3.51 15a9 9 0 1 0 2.13-9.36L1 10"></path></svg>
          <span><strong>Automatic Rollover:</strong> ${rolledOverTasks.length} ${rolledOverTasks.length === 1 ? 'task was' : 'tasks were'} automatically carried over from previous sprint.</span>
        </div>
        ` : ''}
      </div>

      <!-- Controls Bar: Search, Status Filters & Add Task (Unified 1-Row Layout) -->
      <div class="app-controls-bar" style="margin-bottom: 0;">
        <div class="search-filter-row" style="display: flex; align-items: center; justify-content: space-between; gap: 12px; width: 100%;">
          <div style="display: flex; align-items: center; gap: 10px; flex: 1; min-width: 0; flex-wrap: wrap;">
            <div class="search-bar-wrap" style="max-width: 280px; flex: 1 1 200px;">
              <span class="search-icon-wrap">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
              </span>
              <input type="text" class="apple-input search-input" id="cycle-task-search-input" placeholder="Αναζήτηση εργασιών στον κύκλο..." value="${escapeHtml(state.filters.cycleSearch || '')}">
            </div>

            <div class="filter-chips-row">
              <button type="button" class="filter-chip ${statusFilter === 'all' ? 'active' : ''}" data-cycle-status-filter="all">
                <span>All (${stats.total})</span>
              </button>
              <button type="button" class="filter-chip ${statusFilter === 'inProgress' ? 'active' : ''}" data-cycle-status-filter="inProgress">
                <span class="status-dot in-progress" style="width: 6px; height: 6px;"></span>
                <span>In Progress (${stats.inProgress})</span>
              </button>
              <button type="button" class="filter-chip ${statusFilter === 'pending' ? 'active' : ''}" data-cycle-status-filter="pending">
                <span class="status-dot pending" style="width: 6px; height: 6px;"></span>
                <span>Pending (${stats.pending})</span>
              </button>
              <button type="button" class="filter-chip ${statusFilter === 'completed' ? 'active' : ''}" data-cycle-status-filter="completed">
                <span class="status-dot completed" style="width: 6px; height: 6px;"></span>
                <span>Completed (${stats.completed})</span>
              </button>
            </div>
          </div>

          <div style="display: flex; align-items: center; gap: 8px; flex-shrink: 0;">
            <button type="button" class="apple-btn" id="btn-add-task-to-cycle" title="Add Task to Current Cycle (⌘N)">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
              <span>Add Task</span>
            </button>
          </div>
        </div>
      </div>

      <!-- Dense Linear Task Rows List -->
      <div class="linear-task-table" role="table" aria-label="Current Cycle Tasks">
        ${sortedTasks.length > 0 ? sortedTasks.map((task) => renderLinearTaskRow(task)).join('') : `
          <div class="empty-state-box" style="padding: 40px 20px;">
            <p class="apple-subtitle" style="font-size: 13px;">No tasks match the active filters in this cycle.</p>
          </div>
        `}
      </div>
    `;
  }

  function renderUpcomingCyclesTab(upcomingCycles) {
    if (!upcomingCycles.length) {
      return `
        <div class="empty-state-box">
          <div class="empty-state-icon">
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><circle cx="12" cy="12" r="10" stroke-dasharray="5 3"></circle><polyline points="12 6 12 12 16 14"></polyline></svg>
          </div>
          <h4 class="apple-title" style="font-size: 15px; margin: 0;">No upcoming cycles scheduled</h4>
          <p class="apple-subtitle" style="font-size: 13px;">Schedule the next 2-week cycle to plan upcoming sprints ahead.</p>
          <button type="button" class="apple-btn" id="btn-create-upcoming-cycle" style="margin-top: 12px;">Schedule Next Cycle</button>
        </div>
      `;
    }

    return `
      <div class="upcoming-cycles-list">
        ${upcomingCycles
          .map((cycle) => {
            const dateRangeText = formatCycleDateRange(cycle.startDate, cycle.endDate);
            const cycleTasks = getTasksForCycle(cycle.id);
            const now = new Date();
            const startsInDays = Math.max(0, Math.ceil((new Date(cycle.startDate).getTime() - now.getTime()) / (1000 * 60 * 60 * 24)));

            return `
              <div class="cycle-upcoming-card apple-card">
                <div class="cycle-card-hero" style="margin-bottom: 12px;">
                  <div class="cycle-hero-left">
                    <div class="cycle-title-row">
                      <h4 class="cycle-title" style="font-size: 16px;">${escapeHtml(cycle.name)}: ${escapeHtml(dateRangeText)}</h4>
                      <span class="apple-badge badge-purple">Upcoming • 2 Weeks</span>
                    </div>
                    <p class="cycle-subtitle">${escapeHtml(cycle.description || 'Upcoming sprint cadence')}</p>
                  </div>
                  <div class="cycle-hero-right">
                    <span class="cycle-burndown-summary">
                      <strong>Starts in ${startsInDays} ${startsInDays === 1 ? 'day' : 'days'}</strong> • ${cycleTasks.length} ${cycleTasks.length === 1 ? 'task' : 'tasks'} planned
                    </span>
                  </div>
                </div>

                <div style="display: flex; align-items: center; justify-content: space-between; margin-bottom: 10px;">
                  <span style="font-size: 12px; font-weight: 500; color: var(--text-muted);">Planned Scope (${cycleTasks.length})</span>
                  <button type="button" class="apple-btn apple-btn-secondary btn-plan-task-cycle" data-plan-cycle-id="${cycle.id}" style="padding: 4px 10px; font-size: 12px;">
                    <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
                    <span>Add Task</span>
                  </button>
                </div>

                <div class="linear-task-table">
                  ${cycleTasks.length > 0 ? cycleTasks.map((t) => renderLinearTaskRow(t)).join('') : `
                    <div style="padding: 16px; text-align: center; color: var(--text-muted); font-size: 12.5px; background: var(--bg-control); border-radius: 8px;">
                      No tasks assigned yet. Click "Add Task" to plan for this cycle.
                    </div>
                  `}
                </div>
              </div>
            `;
          })
          .join('')}
      </div>
    `;
  }

  function renderPreviousCyclesTab(previousCycles) {
    if (!previousCycles.length) {
      return `
        <div class="empty-state-box">
          <div class="empty-state-icon">
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><circle cx="12" cy="12" r="10"></circle><polyline points="12 6 12 12 16 14"></polyline></svg>
          </div>
          <h4 class="apple-title" style="font-size: 15px; margin: 0;">No completed cycles yet</h4>
          <p class="apple-subtitle" style="font-size: 13px;">When the current cycle ends, completed sprint summaries will appear here.</p>
        </div>
      `;
    }

    return `
      <div class="previous-cycles-list">
        ${previousCycles
          .map((cycle) => {
            const dateRangeText = formatCycleDateRange(cycle.startDate, cycle.endDate);
            const stats = getCycleStats(cycle.id);
            const cycleTasks = getTasksForCycle(cycle.id);

            return `
              <div class="cycle-previous-card apple-card">
                <div class="cycle-card-hero" style="margin-bottom: 12px;">
                  <div class="cycle-hero-left">
                    <div class="cycle-title-row">
                      <h4 class="cycle-title" style="font-size: 16px;">${escapeHtml(cycle.name)}: ${escapeHtml(dateRangeText)}</h4>
                      <span class="apple-badge badge-gray">Completed • Προηγούμενος</span>
                    </div>
                    <p class="cycle-subtitle">${escapeHtml(cycle.description || 'Sprint completed')}</p>
                  </div>
                  <div class="cycle-hero-right">
                    <span class="cycle-burndown-summary">
                      <strong>${stats.completed}/${stats.total} completed (${stats.percent}%)</strong> • Ended ${dateRangeText.split('–')[1] || ''}
                    </span>
                  </div>
                </div>

                <div class="linear-cycle-progress-track" style="margin-bottom: 14px;" title="${stats.completed} completed, ${stats.total} total">
                  <div class="progress-segment-completed" style="width: ${stats.percent}%;"></div>
                </div>

                <div class="linear-task-table">
                  ${cycleTasks.length > 0 ? cycleTasks.map((t) => renderLinearTaskRow(t)).join('') : `
                    <div style="padding: 16px; text-align: center; color: var(--text-muted); font-size: 12.5px;">
                      No archived tasks recorded for this cycle.
                    </div>
                  `}
                </div>
              </div>
            `;
          })
          .join('')}
      </div>
    `;
  }

  function attachCyclesListeners() {
    // 1. Tab switching
    document.querySelectorAll('[data-cycle-tab]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const tab = btn.getAttribute('data-cycle-tab');
        if (state.sidebarSelection) {
          state.sidebarSelection.activeCycleTab = tab;
        }
        renderApp();
      });
    });

    // 2. New Cycle action
    document.getElementById('btn-create-cycle-action')?.addEventListener('click', openNewCycleModal);
    document.getElementById('btn-empty-create-cycle')?.addEventListener('click', openNewCycleModal);
    document.getElementById('btn-create-upcoming-cycle')?.addEventListener('click', openNewCycleModal);

    // 3. Add task to current cycle
    document.getElementById('btn-add-task-to-cycle')?.addEventListener('click', () => {
      const current = getCurrentCycle();
      openNewTaskModal('pending', current ? current.id : null);
    });

    // 4. Plan task in specific upcoming cycle
    document.querySelectorAll('.btn-plan-task-cycle').forEach((btn) => {
      btn.addEventListener('click', () => {
        const cycleId = btn.getAttribute('data-plan-cycle-id');
        openNewTaskModal('pending', cycleId);
      });
    });

    // 5. Search in cycle
    const cycleSearch = document.getElementById('cycle-task-search-input');
    cycleSearch?.addEventListener('input', (e) => {
      state.filters.cycleSearch = e.target.value;
      const table = document.querySelector('.linear-task-table');
      if (table) {
        const current = getCurrentCycle();
        if (current) {
          const stats = getCycleStats(current.id);
          const cycleTasks = getTasksForCycle(current.id);
          const query = (state.filters.cycleSearch || '').trim().toLowerCase();
          const statusFilter = state.filters.cycleStatusFilter || 'all';
          const filtered = cycleTasks.filter((t) => {
            if (statusFilter !== 'all' && t.statusRaw !== statusFilter) return false;
            if (query) {
              const titleMatch = (t.title || '').toLowerCase().includes(query);
              const detailsMatch = (t.taskDetails || '').toLowerCase().includes(query);
              const repoMatch = (t.repoFullName || '').toLowerCase().includes(query);
              if (!titleMatch && !detailsMatch && !repoMatch) return false;
            }
            return true;
          });
          const sorted = [...filtered].sort((a, b) => {
            const order = { inProgress: 0, pending: 1, completed: 2, cancelled: 3 };
            const diff = (order[a.statusRaw] ?? 9) - (order[b.statusRaw] ?? 9);
            if (diff !== 0) return diff;
            return new Date(b.updatedAt || 0) - new Date(a.updatedAt || 0);
          });
          table.innerHTML = sorted.length > 0 ? sorted.map((t) => renderLinearTaskRow(t)).join('') : `
            <div class="empty-state-box" style="padding: 40px 20px;">
              <p class="apple-subtitle" style="font-size: 13px;">No tasks match your search filter.</p>
            </div>
          `;
          attachLinearTaskRowListeners();
        }
      }
    });

    // 6. Status filter chips
    document.querySelectorAll('[data-cycle-status-filter]').forEach((chip) => {
      chip.addEventListener('click', () => {
        const val = chip.getAttribute('data-cycle-status-filter');
        state.filters.cycleStatusFilter = val;
        renderApp();
      });
    });

    // 7. Attach row listeners
    attachLinearTaskRowListeners();
  }

  function openNewCycleModal() {
    const modal = document.getElementById('new-cycle-modal');
    if (!modal) return;

    const cycles = state.cycles && state.cycles.length > 0 ? state.cycles : DEFAULT_CYCLES;
    const maxNum = cycles.reduce((max, c) => Math.max(max, c.number || 0), 0);
    const nextNum = maxNum + 1;
    const nameInput = document.getElementById('new-cycle-name');
    if (nameInput) nameInput.value = `Cycle ${nextNum}`;

    let latestEnd = new Date();
    if (cycles.length > 0) {
      const sorted = [...cycles].sort((a, b) => new Date(b.endDate) - new Date(a.endDate));
      if (sorted[0] && sorted[0].endDate) {
        const nextDayAfterEnd = new Date(new Date(sorted[0].endDate).getTime() + 86400000);
        latestEnd = nextDayAfterEnd.getTime() < Date.now() ? new Date() : nextDayAfterEnd;
      }
    }
    const startDateStr = latestEnd.toISOString().slice(0, 10);
    const endDate = new Date(latestEnd.getTime() + 13 * 86400000);
    const endDateStr = endDate.toISOString().slice(0, 10);

    const startInput = document.getElementById('new-cycle-start');
    const endInput = document.getElementById('new-cycle-end');
    const descInput = document.getElementById('new-cycle-desc');

    if (startInput) startInput.value = startDateStr;
    if (endInput) endInput.value = endDateStr;
    if (descInput) descInput.value = '';

    startInput.onchange = () => {
      if (startInput.value) {
        const s = new Date(startInput.value);
        const e = new Date(s.getTime() + 13 * 86400000);
        if (endInput) endInput.value = e.toISOString().slice(0, 10);
      }
    };

    modal.classList.add('visible');
    setTimeout(() => {
      nameInput?.focus();
    }, 60);
  }

  // --- Account & Profile Settings View (Linear.app Parity) ---
  function renderAccountSettingsContent() {
    const profile = state.userProfile || {};
    const currentColor = profile.avatarColorHex || 'blue';
    const displayName = profile.fullName || (state.settings.userEmail ? state.settings.userEmail.split('@')[0] : 'User');
    const cleanHandle = (profile.userHandle || `@${displayName}`).replace(/^@/, '');
    const userEmail = state.settings.userEmail || DEFAULT_USER_EMAIL;
    const safeCustomPhoto = sanitizeAvatarDataUrl(profile.customAvatarData);
    const hasCustomPhoto = !!safeCustomPhoto;
    const initials = getUserInitials(displayName);
    const colorGrad = (AVATAR_COLORS[currentColor] || AVATAR_COLORS.blue).bg;

    const rawTab = state.accountActiveTab || 'profile';
    const activeTab = ['profile', 'github', 'preferences', 'shortcuts'].includes(rawTab) ? rawTab : 'profile';
    const savedTheme = localStorage.getItem('proglist_theme_preference') || 'system';

    const timeStr = state.settings.lastSyncTimestamp
      ? new Date(state.settings.lastSyncTimestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit', second: '2-digit' })
      : 'Just now';

    const avatarHtml = hasCustomPhoto
      ? `<img src="${safeCustomPhoto}" alt="Profile Avatar" class="account-avatar-img">`
      : `<div class="account-avatar-circle" style="background: ${colorGrad};">${initials}</div>`;

    const ghAccounts = state.gitHubAccounts && state.gitHubAccounts.length > 0
      ? state.gitHubAccounts
      : [];

    const allAvailable = getAllAvailableRepos();

    const ghAccountsHtml = ghAccounts.length > 0
      ? ghAccounts
          .map((acc) => {
            const isAct = acc.isActive !== false;
            const safeUser = escapeHtml(acc.username || 'github_user');
            const safeName = escapeHtml(acc.name || safeUser);
            const userRepos = allAvailable.filter((r) => isRepoOwnedByUser(r, acc.username));
            const accLinked = userRepos.filter((r) => r.isLinked).length;

            return `
              <div class="account-connected-item" data-gh-id="${escapeHtml(acc.id)}">
                <div class="account-connected-left">
                  <div class="account-brand-icon github">
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor">
                      <path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/>
                    </svg>
                  </div>
                  <div>
                    <div class="account-row-title-group">
                      <span class="account-row-title">${safeName}</span>
                      ${isAct ? `
                        <div class="linear-connected-badge">
                          <span class="linear-status-dot-green"></span>
                          <span>Connected</span>
                        </div>
                      ` : ''}
                    </div>
                    <div class="account-row-subtitle">
                      <span>@${safeUser}</span>
                      ${!acc.token ? `<span class="gh-token-warning-pill" title="Reconnect GitHub OAuth to sync private repositories">OAuth token missing</span>` : ''}
                    </div>
                  </div>
                </div>
                <div style="display: flex; align-items: center; gap: 8px;">
                  ${!isAct ? `<button type="button" class="account-action-pill-btn btn-set-active-gh" data-gh-id="${escapeHtml(acc.id)}">Set as Active</button>` : ''}
                  <button type="button" class="account-action-pill-btn btn-manage-gh-repos" data-username="${safeUser}" title="Select repositories for @${safeUser}">
                    <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>
                    <span>Repos (${accLinked})</span>
                  </button>
                  <button type="button" class="account-disconnect-btn btn-disconnect-gh" data-gh-id="${escapeHtml(acc.id)}" title="Disconnect">Disconnect</button>
                </div>
              </div>
            `;
          })
          .join('')
      : `
        <div class="account-empty-state" style="padding: 16px; border: 1px dashed rgba(255, 255, 255, 0.12); border-radius: 8px; text-align: center; margin-bottom: 12px; background: rgba(255, 255, 255, 0.02);">
          <div style="font-size: 13.5px; font-weight: 500; color: var(--text-primary); margin-bottom: 4px;">Δεν υπάρχουν συνδεδεμένοι λογαριασμοί GitHub</div>
          <div style="font-size: 12px; color: var(--text-muted);">Συνδέστε το λογαριασμό σας στο GitHub για να επιλέξετε αποθετήρια και να συγχρονίσετε issues.</div>
        </div>
      `;

    const userKey = safeUserKey(userEmail);
    const dbUrl = (state.settings.firebaseUrl || DEFAULT_FIREBASE_URL).replace(/\/+$/, '');
    const webhookUrl = getSecureWebhookUrl();

    return `
      <div class="linear-settings-container">
        <!-- Linear Settings Header -->
        <div class="linear-settings-header">
          <h2 class="linear-settings-title">Settings</h2>
          <p class="linear-settings-subtitle">Manage your profile, connected GitHub accounts, and preferences.</p>
        </div>

        <!-- Linear Tabs Bar -->
        <div class="linear-settings-tabs" role="tablist">
          <button type="button" class="linear-settings-tab ${activeTab === 'profile' ? 'active' : ''}" data-settings-tab="profile" role="tab">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path><circle cx="12" cy="7" r="4"></circle></svg>
            <span>Profile</span>
          </button>
          <button type="button" class="linear-settings-tab ${activeTab === 'github' ? 'active' : ''}" data-settings-tab="github" role="tab">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor"><path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0024 12c0-6.63-5.37-12-12-12z"/></svg>
            <span>GitHub</span>
          </button>
          <button type="button" class="linear-settings-tab ${activeTab === 'preferences' ? 'active' : ''}" data-settings-tab="preferences" role="tab">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="3"></circle><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"></path></svg>
            <span>Preferences</span>
          </button>
          <button type="button" class="linear-settings-tab ${activeTab === 'shortcuts' ? 'active' : ''}" data-settings-tab="shortcuts" role="tab">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 3a3 3 0 0 0-3 3v12a3 3 0 0 0 3 3 3 3 0 0 0 3-3 3 3 0 0 0-3-3H6a3 3 0 0 0-3 3 3 3 0 0 0 3 3 3 3 0 0 0 3-3V6a3 3 0 0 0-3-3 3 3 0 0 0-3 3 3 3 0 0 0 3 3h12a3 3 0 0 0 3-3 3 3 0 0 0-3-3z"></path></svg>
            <span>Keyboard Shortcuts</span>
          </button>
        </div>

        <!-- ======================================================== -->
        <!-- TAB 1: PROFILE                                           -->
        <!-- ======================================================== -->
        <div class="linear-tab-pane ${activeTab === 'profile' ? 'active' : ''}" data-tab-pane="profile">
          <div class="linear-card">
            <div class="linear-card-header">
              <div class="linear-card-title">Profile Information</div>
              <div class="linear-card-desc">Your display name, handle, and avatar across ProgList.</div>
            </div>

            <!-- Profile Header Row -->
            <div class="account-profile-header-row">
              <div class="account-avatar-wrapper" id="btn-trigger-avatar-upload" title="Change Profile Picture">
                ${avatarHtml}
                <div class="account-avatar-badge" title="Choose photo">
                  <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
                    <path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"></path>
                    <circle cx="12" cy="13" r="4"></circle>
                  </svg>
                </div>
              </div>
              <input type="file" id="account-avatar-file-input" accept="image/*" style="display: none;">
              <div class="account-profile-header-info">
                <div class="account-profile-header-name" id="account-display-name">${escapeHtml(displayName)}</div>
                <div class="account-profile-header-handle" id="account-display-handle">@${escapeHtml(cleanHandle)}</div>
                <div class="account-profile-header-email">${escapeHtml(userEmail)}</div>
              </div>
            </div>

            ${hasCustomPhoto ? `
              <!-- Reset Avatar to Initials -->
              <div style="display: flex; justify-content: flex-start; padding-bottom: 4px;">
                <button type="button" class="account-reset-avatar-btn" id="btn-reset-avatar">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"></polyline><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path></svg>
                  <span>Reset to Default Icon</span>
                </button>
              </div>
            ` : `
              <!-- Avatar Color Picker -->
              <div class="account-color-picker-row">
                <span class="account-color-label">Avatar Color:</span>
                <div class="account-color-circles">
                  ${Object.keys(AVATAR_COLORS).map((key) => {
                    const c = AVATAR_COLORS[key];
                    const isSelected = currentColor === key;
                    return `
                      <button type="button" class="account-color-circle ${isSelected ? 'active' : ''}" data-color="${key}" style="background: ${c.solid};" title="${c.label}">
                      </button>
                    `;
                  }).join('')}
                </div>
              </div>
            `}

            <!-- Form Inputs -->
            <div class="account-form-row">
              <label class="account-form-label" for="account-fullname-input">Full Name</label>
              <input type="text" class="apple-input account-form-input" id="account-fullname-input" value="${escapeHtml(profile.fullName || '')}" placeholder="Full Name">
            </div>

            <div class="account-form-row">
              <label class="account-form-label" for="account-handle-input">Handle (@username)</label>
              <input type="text" class="apple-input account-form-input" id="account-handle-input" value="${escapeHtml(cleanHandle)}" placeholder="Handle (@username)">
            </div>

            <!-- Save Profile Button -->
            <button type="button" class="account-save-profile-btn" id="btn-save-profile-data">
              <span>Save Changes</span>
            </button>
          </div>

          <!-- Account Actions (Discreet Linear style) -->
          <div class="linear-card">
            <div class="linear-card-header">
              <div class="linear-card-title">Account Security</div>
              <div class="linear-card-desc">Session control and permanent data removal.</div>
            </div>

            <div style="display: flex; flex-direction: column; gap: 8px;">
              <button type="button" class="account-action-btn-discreet orange" id="btn-account-signout">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
                  <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"></path>
                  <polyline points="16 17 21 12 16 7"></polyline>
                  <line x1="21" y1="12" x2="9" y2="12"></line>
                </svg>
                <span>Sign Out from ProgList</span>
              </button>

              <div class="account-row-divider"></div>

              <button type="button" class="account-action-btn-discreet red" id="btn-account-delete">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
                  <polyline points="3 6 5 6 21 6"></polyline>
                  <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path>
                  <line x1="10" y1="11" x2="10" y2="17"></line>
                  <line x1="14" y1="11" x2="14" y2="17"></line>
                </svg>
                <span>Delete Account & Data</span>
              </button>
            </div>
          </div>
        </div>

        <!-- ======================================================== -->
        <!-- TAB 2: GITHUB & SYNC                                     -->
        <!-- ======================================================== -->
        <div class="linear-tab-pane ${activeTab === 'github' ? 'active' : ''}" data-tab-pane="github">
          <!-- Connected GitHub Accounts -->
          <div class="linear-card">
            <div class="linear-card-header">
              <div class="linear-card-title">Connected Accounts</div>
              <div class="linear-card-desc">Connected GitHub accounts with selective repository access and issue synchronization.</div>
            </div>

            <!-- GitHub Accounts List -->
            <div>
              ${ghAccountsHtml}
            </div>

            <!-- Add GitHub Account Button -->
            <div class="account-add-github-row" style="padding-top: 4px;">
              <button type="button" class="account-add-github-btn" id="btn-account-add-gh">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5">
                  <circle cx="12" cy="12" r="10"></circle>
                  <line x1="12" y1="8" x2="12" y2="16"></line>
                  <line x1="8" y1="12" x2="16" y2="12"></line>
                </svg>
                <span>Add GitHub Account</span>
              </button>
            </div>
          </div>
        </div>

        <!-- ======================================================== -->
        <!-- TAB 3: PREFERENCES                                       -->
        <!-- ======================================================== -->
        <div class="linear-tab-pane ${activeTab === 'preferences' ? 'active' : ''}" data-tab-pane="preferences">
          <!-- Theme Picker -->
          <div class="linear-card">
            <div class="linear-card-header">
              <div class="linear-card-title">Appearance</div>
              <div class="linear-card-desc">Choose your preferred visual theme for ProgList.</div>
            </div>

            <div class="linear-theme-grid">
              <div class="linear-theme-tile ${savedTheme === 'dark' ? 'active' : ''}" data-linear-theme="dark">
                <div class="linear-theme-tile-top">
                  <div class="linear-theme-tile-icon">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"></path></svg>
                  </div>
                  ${savedTheme === 'dark' ? `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="var(--accent-blue)" stroke-width="2.5"><polyline points="20 6 9 17 4 12"></polyline></svg>` : ''}
                </div>
                <div>
                  <div class="linear-theme-tile-title">Dark</div>
                  <div class="linear-theme-tile-desc">Deep tones for focused developer workflow</div>
                </div>
              </div>

              <div class="linear-theme-tile ${savedTheme === 'light' ? 'active' : ''}" data-linear-theme="light">
                <div class="linear-theme-tile-top">
                  <div class="linear-theme-tile-icon">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="5"></circle><line x1="12" y1="1" x2="12" y2="3"></line><line x1="12" y1="21" x2="12" y2="23"></line><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"></line><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"></line><line x1="1" y1="12" x2="3" y2="12"></line><line x1="21" y1="12" x2="23" y2="12"></line><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"></line><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"></line></svg>
                  </div>
                  ${savedTheme === 'light' ? `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="var(--accent-blue)" stroke-width="2.5"><polyline points="20 6 9 17 4 12"></polyline></svg>` : ''}
                </div>
                <div>
                  <div class="linear-theme-tile-title">Light</div>
                  <div class="linear-theme-tile-desc">Crisp bright daylight canvas</div>
                </div>
              </div>

              <div class="linear-theme-tile ${savedTheme === 'system' ? 'active' : ''}" data-linear-theme="system">
                <div class="linear-theme-tile-top">
                  <div class="linear-theme-tile-icon">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="2" y="3" width="20" height="14" rx="2" ry="2"></rect><line x1="8" y1="21" x2="16" y2="21"></line><line x1="12" y1="17" x2="12" y2="21"></line></svg>
                  </div>
                  ${savedTheme === 'system' ? `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="var(--accent-blue)" stroke-width="2.5"><polyline points="20 6 9 17 4 12"></polyline></svg>` : ''}
                </div>
                <div>
                  <div class="linear-theme-tile-title">System</div>
                  <div class="linear-theme-tile-desc">Automatically match system theme</div>
                </div>
              </div>
            </div>
          </div>
        </div>

        <!-- ======================================================== -->
        <!-- TAB 4: KEYBOARD SHORTCUTS                                -->
        <!-- ======================================================== -->
        <div class="linear-tab-pane ${activeTab === 'shortcuts' ? 'active' : ''}" data-tab-pane="shortcuts">
          <div class="linear-card">
            <div class="linear-card-header">
              <div class="linear-card-title">Keyboard Shortcuts</div>
              <div class="linear-card-desc">Quickly create, search, and navigate without leaving the keyboard.</div>
            </div>

            <div class="linear-shortcuts-group">
              <div class="linear-shortcuts-group-title">Tasks &amp; Command Palette</div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Open Command Palette</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">K</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Quick create task (Linear standard)</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">C</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Create new task</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">N</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Create new local project</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⇧</span><span class="linear-kbd">⌘</span><span class="linear-kbd">N</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Search tasks and repositories</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">F</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Close modal or clear search</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">Esc</span></div>
              </div>
            </div>

            <div class="linear-shortcuts-group" style="margin-top: 10px;">
              <div class="linear-shortcuts-group-title">Navigation &amp; Views</div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Toggle sidebar collapse</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">B</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Switch to List view</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">1</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Switch to Board view</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">2</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Open Settings</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">⌘</span><span class="linear-kbd">3</span></div>
              </div>
            </div>

            <div class="linear-shortcuts-group" style="margin-top: 10px;">
              <div class="linear-shortcuts-group-title">Triage Review</div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Accept &amp; move to project</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">E</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Decline or mark duplicate</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">X</span></div>
              </div>
              <div class="linear-shortcut-row">
                <span class="linear-shortcut-label">Next / Previous triage item</span>
                <div class="linear-shortcut-keys"><span class="linear-kbd">J</span><span class="linear-kbd">K</span></div>
              </div>
            </div>
          </div>
        </div>
      </div>
    `;
  }

  function attachAccountSettingsListeners() {
    // 0. Linear Tabs Switching
    document.querySelectorAll('.linear-settings-tab').forEach((tab) => {
      tab.addEventListener('click', () => {
        const target = tab.getAttribute('data-settings-tab');
        state.accountActiveTab = target;
        document.querySelectorAll('.linear-settings-tab').forEach((t) => t.classList.toggle('active', t === tab));
        document.querySelectorAll('.linear-tab-pane').forEach((p) => {
          p.classList.toggle('active', p.getAttribute('data-tab-pane') === target);
        });
        tab.scrollIntoView({ behavior: 'smooth', block: 'nearest', inline: 'center' });
        hapticFeedback();
      });
    });

    // Ensure active tab is visible in scroll container
    const initialActiveTab = document.querySelector('.linear-settings-tab.active');
    if (initialActiveTab) {
      setTimeout(() => {
        initialActiveTab.scrollIntoView({ behavior: 'auto', block: 'nearest', inline: 'center' });
      }, 50);
    }

    // 0.1 Theme Switcher in Preferences
    document.querySelectorAll('.linear-theme-tile').forEach((tile) => {
      tile.addEventListener('click', () => {
        const theme = tile.getAttribute('data-linear-theme');
        if (window.applyTheme) {
          window.applyTheme(theme);
        } else {
          const root = document.documentElement;
          const body = document.body;
          if (theme === 'system') {
            root.removeAttribute('data-theme');
            body.classList.remove('light-theme', 'dark-theme');
            localStorage.removeItem('proglist_theme_preference');
          } else if (theme === 'light') {
            root.setAttribute('data-theme', 'light');
            body.classList.add('light-theme');
            body.classList.remove('dark-theme');
            localStorage.setItem('proglist_theme_preference', 'light');
          } else {
            root.setAttribute('data-theme', 'dark');
            body.classList.add('dark-theme');
            body.classList.remove('light-theme');
            localStorage.setItem('proglist_theme_preference', 'dark');
          }
        }
        document.querySelectorAll('.linear-theme-tile').forEach((t) => {
          t.classList.toggle('active', t.getAttribute('data-linear-theme') === theme);
        });
        showToast(`Theme changed to ${theme.charAt(0).toUpperCase() + theme.slice(1)}`);
        hapticFeedback();
      });
    });

    // 1. Color Picker
    document.querySelectorAll('.account-color-circle').forEach((btn) => {
      btn.addEventListener('click', () => {
        const color = btn.getAttribute('data-color');
        if (!color || !AVATAR_COLORS[color]) return;
        state.userProfile.avatarColorHex = color;
        saveLocalState();
        renderSidebar();
        renderDetailPane();
        hapticFeedback();
      });
    });

    // 2. Avatar Upload Trigger
    const fileInput = document.getElementById('account-avatar-file-input');
    document.getElementById('btn-trigger-avatar-upload')?.addEventListener('click', () => {
      fileInput?.click();
    });

    fileInput?.addEventListener('change', (e) => {
      const file = e.target.files?.[0];
      if (!file) return;
      if (!file.type.startsWith('image/')) {
        showToast('Please select a valid image file.');
        return;
      }
      const reader = new FileReader();
      reader.onload = (event) => {
        state.userProfile.customAvatarData = event.target.result;
        saveLocalState();
        renderSidebar();
        renderDetailPane();
        showToast('Profile image updated!');
        hapticFeedback();
        triggerAutoSync(500);
      };
      reader.readAsDataURL(file);
    });

    // 3. Reset Avatar Button
    document.getElementById('btn-reset-avatar')?.addEventListener('click', () => {
      state.userProfile.customAvatarData = '';
      saveLocalState();
      renderSidebar();
      renderDetailPane();
      showToast('Reset to default icon!');
      hapticFeedback();
      triggerAutoSync(500);
    });

    // 4. Save Profile Form Data
    document.getElementById('btn-save-profile-data')?.addEventListener('click', () => {
      const nameInput = document.getElementById('account-fullname-input')?.value || '';
      const handleInput = document.getElementById('account-handle-input')?.value || '';

      const cleanName = nameInput.trim();
      const cleanHandle = handleInput.trim().replace(/^@/, '');

      state.userProfile.fullName = cleanName || 'User';
      state.userProfile.userHandle = cleanHandle ? `@${cleanHandle}` : `@${state.userProfile.fullName}`;

      saveLocalState();
      renderSidebar();
      renderDetailPane();
      showToast('Profile details saved successfully!');
      hapticFeedback();
      triggerAutoSync(400);
    });

    // 5. GitHub Accounts: Set Active
    document.querySelectorAll('.btn-set-active-gh').forEach((btn) => {
      btn.addEventListener('click', () => {
        const ghId = btn.getAttribute('data-gh-id');
        if (!ghId || !state.gitHubAccounts) return;
        state.gitHubAccounts.forEach((acc) => {
          acc.isActive = (acc.id === ghId);
        });
        saveLocalState();
        renderDetailPane();
        showToast(`Account @${ghId} set as active!`);
        hapticFeedback();
      });
    });

    // 8. GitHub Accounts: Disconnect
    document.querySelectorAll('.btn-disconnect-gh').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const ghId = btn.getAttribute('data-gh-id');
        if (!ghId || !state.gitHubAccounts) return;
        const confirmed = await showConfirm({
          title: 'Disconnect GitHub Account',
          message: `Are you sure you want to disconnect account @${ghId} from ProgList?`,
          confirmText: 'Disconnect',
          cancelText: 'Cancel',
          isDestructive: true,
          icon: 'danger'
        });
        if (confirmed) {
          const removedAccount = state.gitHubAccounts.find((a) => a.id === ghId);
          const removedUsername = (removedAccount?.username || ghId).trim().toLowerCase();
          state.gitHubAccounts = state.gitHubAccounts.filter((a) => a.id !== ghId);
          if (state.gitHubAccounts.length > 0 && !state.gitHubAccounts.some((a) => a.isActive)) {
            state.gitHubAccounts[0].isActive = true;
          }

          if (state.gitHubAccounts.length === 0) {
            state.gitHubDiscoveredRepos = [];
            state.projects = (state.projects || []).filter((p) => p.isLocal);
          } else {
            state.gitHubDiscoveredRepos = (state.gitHubDiscoveredRepos || []).filter(
              (r) => !isRepoOwnedByUser(r, removedUsername)
            );
            state.projects = (state.projects || []).filter(
              (p) => p.isLocal || !isRepoOwnedByUser(p, removedUsername)
            );
          }

          if (
            state.sidebarSelection &&
            state.sidebarSelection.type === 'project' &&
            !isGitHubRepoAccessible(state.sidebarSelection.repoFullName)
          ) {
            state.sidebarSelection = { type: 'folder', folderId: GITHUB_FOLDER_ID };
          }

          saveLocalState();
          renderApp();
          triggerAutoSync();
          showToast(`Account @${ghId} disconnected.`);
          hapticFeedback();
        }
      });
    });

    // 8.5 Manage Repositories Buttons
    document.querySelectorAll('.btn-manage-gh-repos').forEach((btn) => {
      btn.addEventListener('click', () => {
        const username = btn.getAttribute('data-username');
        openRepoAccessModal(username);
      });
    });

    document.getElementById('btn-account-manage-repos')?.addEventListener('click', () => {
      openRepoAccessModal();
    });

    // 9. Add GitHub Account via Official GitHub OAuth Page
    document.getElementById('btn-account-add-gh')?.addEventListener('click', (e) => {
      e.preventDefault();
      hapticFeedback();
      if (typeof window.__startOfficialGitHubOAuth === 'function') {
        window.__startOfficialGitHubOAuth('link');
      } else {
        showToast('GitHub OAuth launcher unavailable.');
      }
    });

    // 10. Sign Out from ProgList
    document.getElementById('btn-account-signout')?.addEventListener('click', async () => {
      const confirmed = await showConfirm({
        title: 'Sign Out from ProgList',
        message: 'You will be signed out from the app and returned to the sign-in screen.',
        confirmText: 'Sign Out',
        cancelText: 'Cancel',
        isDestructive: false,
        icon: 'warning'
      });
      if (confirmed) {
        saveLocalState();
        state.settings.userEmail = '';
        state.settings.firebaseAuthToken = '';
        state.gitHubAccounts = [];
        state.gitHubDiscoveredRepos = [];
        state.projects = [];
        state.tasks = [];
        state.userProfile = { fullName: '', userHandle: '', userEmail: '', avatarColorHex: 'blue', customAvatarData: '' };
        state.activeView = 'signin';
        localStorage.setItem(STORAGE_KEYS.SETTINGS, JSON.stringify(state.settings));
        localStorage.setItem(STORAGE_KEYS.ACTIVE_VIEW, 'signin');
        const fbAuth = getFirebaseAuthInstance();
        if (fbAuth) fbAuth.signOut().catch(() => {});
        switchView('signin');
        showToast('Signed out from ProgList.');
      }
    });

    // 11. Delete Account & Permanent Data Reset
    document.getElementById('btn-account-delete')?.addEventListener('click', async () => {
      const confirm1 = await showConfirm({
        title: 'Permanently Delete Account?',
        message: 'Are you sure you want to permanently delete your account?\n\nAll tasks, projects, connections, and cloud sync data will be irreversibly erased. The app will return to its initial state.',
        confirmText: 'Delete Account',
        cancelText: 'Cancel',
        isDestructive: true,
        icon: 'danger'
      });
      if (confirm1) {
        try {
          const userEmail = state.settings.userEmail || DEFAULT_USER_EMAIL;
          const userKey = safeUserKey(userEmail);
          const dbUrl = (state.settings.firebaseUrl || DEFAULT_FIREBASE_URL).replace(/\/+$/, '');
          await fetch(`${dbUrl}/users/${userKey}.json`, { method: 'DELETE' });
        } catch (e) {
          console.warn('[ProgList Delete] Remote cloud wipe error:', e);
        }
        localStorage.clear();
        showToast('Account and all data deleted.');
        setTimeout(() => {
          window.location.reload();
        }, 600);
      }
    });
  }

  // --- Task Cards List Builder ---
  function renderFilteredTaskList(repoFilter) {
    const query = (state.filters.search || '').trim().toLowerCase();
    const statusFilter = state.filters.status;
    const catFilter = state.filters.category;
    const projectFilter = repoFilter || state.filters.project;

    const filtered = state.tasks.filter((t) => {
      if (t.isTriage) return false;
      if (!isTaskVisibleForActiveAccounts(t)) return false;

      // Repo filter
      if (projectFilter && projectFilter !== 'all') {
        if (t.repoFullName !== projectFilter) return false;
      }

      // Status filter
      if (statusFilter !== 'all') {
        if (statusFilter === 'overdue' && !isTaskOverdue(t)) return false;
        if (statusFilter === 'pending' && t.statusRaw !== 'pending') return false;
        if (statusFilter === 'inProgress' && t.statusRaw !== 'inProgress') return false;
        if (statusFilter === 'completed' && t.statusRaw !== 'completed') return false;
      }

      // Category filter
      if (catFilter !== 'all' && t.categoryRaw !== catFilter) return false;

      // Query filter
      if (query) {
        const titleMatch = (t.title || '').toLowerCase().includes(query);
        const detailsMatch = (t.taskDetails || '').toLowerCase().includes(query);
        const repoMatch = (t.repoFullName || '').toLowerCase().includes(query);
        const issueMatch = t.gitHubIssueNumber && String(t.gitHubIssueNumber).includes(query.replace('#', ''));
        if (!titleMatch && !detailsMatch && !repoMatch && !issueMatch) return false;
      }

      return true;
    });

    if (filtered.length === 0) {
      return `
        <div class="empty-state-box">
          <div class="empty-state-icon"><svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><circle cx="12" cy="12" r="10"></circle><polyline points="16 9 10 15 8 13"></polyline></svg></div>
          <h4 class="apple-title" style="font-size: 15px; margin: 0;">No tasks found</h4>
          <p class="apple-subtitle" style="font-size: 13px;">Everything is organized or try adjusting your search filters.</p>
        </div>
      `;
    }

    // Sort: InProgress first, then Pending, then Completed
    const sorted = [...filtered].sort((a, b) => {
      const order = { inProgress: 0, pending: 1, completed: 2, cancelled: 3 };
      const diff = (order[a.statusRaw] ?? 9) - (order[b.statusRaw] ?? 9);
      if (diff !== 0) return diff;
      return new Date(b.updatedAt || 0) - new Date(a.updatedAt || 0);
    });

    return sorted.map((task) => renderLinearTaskRow(task)).join('');
  }

  // --- Linear-Grade Dense Task Row Builder (linear.app Parity) ---
  function renderLinearTaskRow(task) {
    const isFocused = state.focusedTaskId === task.id;
    const isCompleted = task.statusRaw === 'completed';
    const isOverdue = isTaskOverdue(task);
    const slaUrgent = isTaskSlaUrgent(task);

    const prioKey = (task.priorityRaw || 'none').toLowerCase();
    const prio = LINEAR_PRIORITY_MAP[prioKey] || LINEAR_PRIORITY_MAP.none;

    const statKey = task.statusRaw || 'pending';
    const stat = LINEAR_STATUS_MAP[statKey] || LINEAR_STATUS_MAP.pending;

    const cat = CATEGORY_MAP[task.categoryRaw] || { label: 'Task' };
    const dateText = formatCompactDate(task.dueDate || task.createdAt || task.updatedAt);
    const authorDisplayName = task.gitHubAuthor || task.assignee || state.userProfile.fullName || 'User';
    const assigneeInitials = getUserInitials(authorDisplayName);
    const safeAuthorAvatar = (typeof task.gitHubAuthorAvatarURL === 'string' && /^https:\/\//i.test(task.gitHubAuthorAvatarURL))
      ? `<img src="${escapeHtml(task.gitHubAuthorAvatarURL)}" alt="${escapeHtml(authorDisplayName)}" class="gh-author-avatar-img">`
      : escapeHtml(assigneeInitials);

    const identifier = task.identifier || (task.gitHubIssueNumber ? `ISSUE-${task.gitHubIssueNumber}` : '');
    const issueTag = identifier
      ? `<span class="linear-issue-identifier" data-copy-branch="${task.id}" title="Linear Issue ${escapeHtml(identifier)} • Click to copy Git branch">${escapeHtml(identifier)}</span>`
      : '';
    const ghIssuePill = renderGitHubIssueBadgeHtml(task);
    const ghLabelsHtml = renderGitHubLabelsHtml(task, 2);
    const ghCommentsHtml = (typeof task.gitHubCommentsCount === 'number' && task.gitHubCommentsCount > 0)
      ? `<span class="gh-comments-badge" title="${task.gitHubCommentsCount} GitHub comments">${GITHUB_ISSUE_ICONS.comments}<span>${task.gitHubCommentsCount}</span></span>`
      : '';

    const repoName = task.repoFullName ? (task.repoFullName.includes('/') ? task.repoFullName.split('/')[1] : task.repoFullName) : 'Local';
    const branchCmd = getGitBranchCommand(task);

    const taskCycle = task.cycleId ? getCycleById(task.cycleId) : null;
    const cyclePill = taskCycle
      ? `<span class="linear-cycle-pill" title="${escapeHtml(taskCycle.name)} (${formatCycleDateRange(taskCycle.startDate, taskCycle.endDate)})">
          <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10" stroke-dasharray="5 3"></circle><path d="M12 6v6l4 2"></path></svg>
          <span>${escapeHtml(taskCycle.name)}</span>
        </span>`
      : '';

    const rolloverBadge = task.rolledOverFrom
      ? `<span class="linear-rollover-badge" title="Rolled over from previous cycle">
          <svg width="9" height="9" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><polyline points="1 4 1 10 7 10"></polyline><path d="M3.51 15a9 9 0 1 0 2.13-9.36L1 10"></path></svg>
          <span>Rollover</span>
        </span>`
      : '';

    return `
      <div class="linear-task-row ${isFocused ? 'is-focused' : ''} ${isCompleted ? 'status-completed' : ''}" data-task-id="${task.id}" tabindex="0" role="row" aria-label="${escapeHtml(task.title)}">
        <div class="linear-row-top">
          <div class="linear-row-left">
            ${slaUrgent ? `<span class="sla-pulse-wrapper" title="SLA Alert: Urgent deadline in <24h"><span class="sla-pulse-dot"></span></span>` : ''}
            <button type="button" class="linear-status-btn" data-linear-status-btn="${task.id}" title="Status: ${stat.label} (Press S)">
              ${stat.svg}
            </button>
            <button type="button" class="linear-priority-btn" data-linear-priority-btn="${task.id}" title="Priority: ${prio.label} (Press P)">
              ${prio.svg}
            </button>
            ${issueTag}
            ${ghIssuePill}
          </div>

          <span class="linear-task-title ${isCompleted ? 'completed' : ''}">${escapeHtml(task.title)}</span>
          <div class="linear-mobile-avatar hide-desktop" title="${escapeHtml(authorDisplayName)}">${safeAuthorAvatar}</div>
        </div>

        <div class="linear-row-bottom">
          <div class="linear-row-metadata">
            <span class="linear-project-pill" title="${escapeHtml(task.repoFullName || 'Local')}">${escapeHtml(repoName)}</span>
            <span class="linear-category-pill cat-${task.categoryRaw}">${escapeHtml(cat.label)}</span>
            ${ghLabelsHtml}
            ${ghCommentsHtml}
            ${cyclePill}
            ${rolloverBadge}
            ${isOverdue ? `
              <span class="linear-task-date is-overdue" title="Overdue: ${task.dueDate}">
                <svg class="overdue-warning-icon" width="11" height="11" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="6" stroke="currentColor" stroke-width="1.6"/><path d="M8 5v3.5M8 11h.01" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/></svg>
                <span class="overdue-tag">Overdue</span>
                <span>${dateText}</span>
              </span>
            ` : (dateText ? `<span class="linear-task-date">${dateText}</span>` : '')}
          </div>

          <div class="linear-row-actions">
            <button type="button" class="linear-copy-branch-btn" data-copy-branch="${task.id}" title="Copy Git Branch: ${escapeHtml(branchCmd)}" aria-label="Copy Git Branch">
              <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="6" y1="3" x2="6" y2="15"></line><circle cx="18" cy="6" r="3"></circle><circle cx="6" cy="18" r="3"></circle><path d="M18 9a9 9 0 0 1-9 9"></path></svg>
              <span class="branch-btn-label">Branch</span>
            </button>
            <div class="linear-task-avatar hide-mobile" title="${escapeHtml(authorDisplayName)}">${safeAuthorAvatar}</div>
          </div>
        </div>
      </div>
    `;
  }

  function attachLinearTaskRowListeners() {
    document.querySelectorAll('.linear-task-row').forEach((row) => {
      const taskId = row.getAttribute('data-task-id');

      row.addEventListener('click', (e) => {
        if (e.target.closest('[data-linear-priority-btn]') || e.target.closest('[data-linear-status-btn]') || e.target.closest('[data-copy-branch]') || e.target.closest('[data-stop-row-click]')) {
          return;
        }
        state.focusedTaskId = taskId;
        updateFocusedTaskRow();
        openEditModal(taskId);
      });

      row.addEventListener('focus', () => {
        state.focusedTaskId = taskId;
        updateFocusedTaskRow();
      });
    });

    document.querySelectorAll('.linear-task-row [data-copy-branch]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const taskId = btn.getAttribute('data-copy-branch');
        const task = state.tasks.find((t) => t.id === taskId);
        if (task) {
          copyGitBranch(task, btn);
        }
      });
    });

    document.querySelectorAll('[data-linear-priority-btn]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const taskId = btn.getAttribute('data-linear-priority-btn');
        state.focusedTaskId = taskId;
        updateFocusedTaskRow();
        openPriorityPopover(taskId, btn);
      });
    });

    document.querySelectorAll('[data-linear-status-btn]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const taskId = btn.getAttribute('data-linear-status-btn');
        state.focusedTaskId = taskId;
        updateFocusedTaskRow();
        openStatusPopover(taskId, btn);
      });
    });
  }

  function updateFocusedTaskRow() {
    document.querySelectorAll('.linear-task-row').forEach((row) => {
      const isFocused = row.getAttribute('data-task-id') === state.focusedTaskId;
      row.classList.toggle('is-focused', isFocused);
    });
  }

  function openStatusPopover(taskId, triggerEl) {
    const pop = document.getElementById('linear-status-popover');
    if (!pop) return;

    if (state.activePopover && state.activePopover.taskId === taskId && state.activePopover.type === 'status') {
      closeLinearPopovers();
      return;
    }

    closeLinearPopovers();
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    const statuses = [
      { key: 'pending', label: 'Pending', kbd: '1', svg: LINEAR_STATUS_MAP.pending.svg },
      { key: 'inProgress', label: 'In Progress', kbd: '2', svg: LINEAR_STATUS_MAP.inProgress.svg },
      { key: 'completed', label: 'Completed', kbd: '3', svg: LINEAR_STATUS_MAP.completed.svg },
      { key: 'cancelled', label: 'Cancelled', kbd: '4', svg: LINEAR_STATUS_MAP.cancelled.svg }
    ];

    pop.innerHTML = `
      <div class="linear-popover-header"><span>Status</span><kbd>S</kbd></div>
      ${statuses.map(s => `
        <div class="linear-popover-item ${task.statusRaw === s.key ? 'selected' : ''}" data-set-status="${s.key}">
          <span style="display: inline-flex; align-items: center;">${s.svg}</span>
          <span>${s.label}</span>
          <kbd>${s.kbd}</kbd>
        </div>
      `).join('')}
    `;

    const rect = triggerEl.getBoundingClientRect();
    pop.style.display = 'flex';
    pop.style.top = `${rect.bottom + window.scrollY + 4}px`;
    pop.style.left = `${Math.max(10, Math.min(rect.left + window.scrollX, window.innerWidth - 190))}px`;

    pop.querySelectorAll('[data-set-status]').forEach(item => {
      item.addEventListener('click', (e) => {
        e.stopPropagation();
        const newStatus = item.getAttribute('data-set-status');
        setTaskStatus(taskId, newStatus);
        closeLinearPopovers();
      });
    });

    state.activePopover = { type: 'status', taskId, triggerEl };
  }

  function openPriorityPopover(taskId, triggerEl) {
    const pop = document.getElementById('linear-priority-popover');
    if (!pop) return;

    if (state.activePopover && state.activePopover.taskId === taskId && state.activePopover.type === 'priority') {
      closeLinearPopovers();
      return;
    }

    closeLinearPopovers();
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    const priorities = [
      { key: 'urgent', label: 'Urgent', kbd: '1', svg: LINEAR_PRIORITY_MAP.urgent.svg },
      { key: 'high', label: 'High', kbd: '2', svg: LINEAR_PRIORITY_MAP.high.svg },
      { key: 'medium', label: 'Medium', kbd: '3', svg: LINEAR_PRIORITY_MAP.medium.svg },
      { key: 'low', label: 'Low', kbd: '4', svg: LINEAR_PRIORITY_MAP.low.svg },
      { key: 'none', label: 'No Priority', kbd: '0', svg: LINEAR_PRIORITY_MAP.none.svg }
    ];

    pop.innerHTML = `
      <div class="linear-popover-header"><span>Priority</span><kbd>P</kbd></div>
      ${priorities.map(p => `
        <div class="linear-popover-item ${(task.priorityRaw || 'none').toLowerCase() === p.key ? 'selected' : ''}" data-set-priority="${p.key}">
          <span style="display: inline-flex; align-items: center;">${p.svg}</span>
          <span>${p.label}</span>
          <kbd>${p.kbd}</kbd>
        </div>
      `).join('')}
    `;

    const rect = triggerEl.getBoundingClientRect();
    pop.style.display = 'flex';
    pop.style.top = `${rect.bottom + window.scrollY + 4}px`;
    pop.style.left = `${Math.max(10, Math.min(rect.left + window.scrollX, window.innerWidth - 190))}px`;

    pop.querySelectorAll('[data-set-priority]').forEach(item => {
      item.addEventListener('click', (e) => {
        e.stopPropagation();
        const newPriority = item.getAttribute('data-set-priority');
        setTaskPriority(taskId, newPriority);
        closeLinearPopovers();
      });
    });

    state.activePopover = { type: 'priority', taskId, triggerEl };
  }

  function closeLinearPopovers() {
    const popS = document.getElementById('linear-status-popover');
    const popP = document.getElementById('linear-priority-popover');
    if (popS) popS.style.display = 'none';
    if (popP) popP.style.display = 'none';
    state.activePopover = null;
    closeProjectContextMenu();
  }

  function closeProjectContextMenu() {
    const overlay = document.getElementById('project-context-overlay');
    const menu = document.getElementById('project-context-menu');
    if (overlay) {
      overlay.style.display = 'none';
      overlay.setAttribute('aria-hidden', 'true');
    }
    if (menu) {
      menu.innerHTML = '';
    }
    document.querySelectorAll('.project-context-pressing').forEach((el) => el.classList.remove('project-context-pressing'));
  }

  function openProjectContextMenu(repoFullName, clientX = 0, clientY = 0) {
    const overlay = document.getElementById('project-context-overlay');
    const menu = document.getElementById('project-context-menu');
    if (!overlay || !menu || !repoFullName) return;

    const project = (state.projects || []).find((p) => p && p.fullName === repoFullName);
    if (!project) return;

    closeLinearPopovers();

    const isGh = !project.isLocal;
    const iconSvg = isGh
      ? `<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path fill-rule="evenodd" clip-rule="evenodd" d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>`
      : `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 17 10 11 4 5"></polyline><line x1="12" y1="19" x2="20" y2="19"></line></svg>`;

    const actions = [
      {
        id: 'open',
        label: 'Άνοιγμα Project',
        icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"></circle><polyline points="12 16 16 12 12 8"></polyline><line x1="8" y1="12" x2="16" y2="12"></line></svg>`,
        onSelect: () => selectProject(project.fullName)
      },
      {
        id: 'new-task',
        label: 'Νέο Task στο Project',
        icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>`,
        onSelect: () => openNewTaskModal('pending', undefined, project.fullName)
      },
      {
        id: 'export-llm',
        label: 'Αντιγραφή AI Context',
        icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path></svg>`,
        onSelect: () => exportLLMContext(project.fullName)
      }
    ];

    if (isGh) {
      actions.push(
        {
          id: 'sync-issues',
          label: 'Συγχρονισμός Issues',
          icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="23 4 23 10 17 10"></polyline><path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"></path></svg>`,
          onSelect: () => syncGitHubIssuesForRepo(project.fullName, { showToast: true, force: true })
        },
        {
          id: 'open-github',
          label: 'Άνοιγμα στο GitHub',
          icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"></path><polyline points="15 3 21 3 21 9"></polyline><line x1="10" y1="14" x2="21" y2="3"></line></svg>`,
          onSelect: () => window.open(`https://github.com/${project.fullName}`, '_blank', 'noopener,noreferrer')
        },
        { divider: true },
        {
          id: 'unlink',
          label: 'Αποσύνδεση Repo',
          icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18.84 12.25l1.72-1.71h-.02a5.004 5.004 0 0 0-.12-7.07 5.006 5.006 0 0 0-6.95 0l-1.72 1.71"></path><path d="M5.17 11.75l-1.71 1.71a5.004 5.004 0 0 0 .12 7.07 5.006 5.006 0 0 0 6.95 0l1.71-1.71"></path><line x1="8" y1="2" x2="8" y2="5"></line><line x1="2" y1="8" x2="5" y2="8"></line><line x1="16" y1="19" x2="16" y2="22"></line><line x1="19" y1="16" x2="22" y2="16"></line></svg>`,
          onSelect: () => unlinkGitHubProject(project.fullName)
        },
        {
          id: 'delete',
          label: 'Διαγραφή Project',
          destructive: true,
          icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"></polyline><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path></svg>`,
          onSelect: () => deleteProject(project.fullName)
        }
      );
    } else {
      actions.push(
        {
          id: 'rename',
          label: 'Μετονομασία Project',
          icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"></path><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"></path></svg>`,
          onSelect: () => renameProject(project.fullName)
        },
        { divider: true },
        {
          id: 'delete',
          label: 'Διαγραφή Project',
          destructive: true,
          icon: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"></polyline><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path></svg>`,
          onSelect: () => deleteProject(project.fullName)
        }
      );
    }

    const itemsHtml = actions.map((item) => {
      if (item.divider) return `<div class="project-context-divider"></div>`;
      return `
        <button type="button" class="project-context-item ${item.destructive ? 'is-destructive' : ''}" data-project-ctx-action="${item.id}" role="menuitem">
          ${item.icon}
          <span>${escapeHtml(item.label)}</span>
        </button>
      `;
    }).join('');

    menu.innerHTML = `
      <div class="project-context-sheet-handle" aria-hidden="true"></div>
      <div class="project-context-header">
        <span class="project-context-header-icon">${iconSvg}</span>
        <div class="project-context-header-text">
          <div class="project-context-title">${escapeHtml(project.name)}</div>
          <div class="project-context-subtitle">${escapeHtml(project.fullName)}</div>
        </div>
      </div>
      ${itemsHtml}
      <button type="button" class="project-context-cancel-btn" id="project-context-cancel-btn">Ακύρωση</button>
    `;

    overlay.style.display = window.innerWidth <= 640 ? 'flex' : 'block';
    overlay.setAttribute('aria-hidden', 'false');

    if (window.innerWidth > 640) {
      const rect = menu.getBoundingClientRect();
      const pad = 10;
      const vw = window.innerWidth;
      const vh = window.innerHeight;
      const clampedLeft = Math.max(pad, Math.min(clientX, vw - rect.width - pad));
      const clampedTop = Math.max(pad, Math.min(clientY, vh - rect.height - pad));
      menu.style.left = `${clampedLeft}px`;
      menu.style.top = `${clampedTop}px`;
    } else {
      menu.style.left = '';
      menu.style.top = '';
    }

    menu.querySelectorAll('[data-project-ctx-action]').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const actionId = btn.getAttribute('data-project-ctx-action');
        const found = actions.find((a) => a.id === actionId);
        closeProjectContextMenu();
        if (found && typeof found.onSelect === 'function') {
          found.onSelect();
        }
      });
    });

    document.getElementById('project-context-cancel-btn')?.addEventListener('click', (e) => {
      e.stopPropagation();
      closeProjectContextMenu();
    });
  }

  function attachProjectContextTriggers(el, repoFullName) {
    if (!el || !repoFullName || el.dataset.projectCtxBound === '1') return;
    el.dataset.projectCtxBound = '1';

    // Desktop right-click
    el.addEventListener('contextmenu', (e) => {
      e.preventDefault();
      e.stopPropagation();
      openProjectContextMenu(repoFullName, e.clientX, e.clientY);
    });

    // Mobile long-press (~460ms) without breaking scroll or normal taps
    let pressTimer = null;
    let pressAnimTimer = null;
    let startX = 0;
    let startY = 0;

    const clearPressTimers = () => {
      if (pressTimer) {
        clearTimeout(pressTimer);
        pressTimer = null;
      }
      if (pressAnimTimer) {
        clearTimeout(pressAnimTimer);
        pressAnimTimer = null;
      }
      el.classList.remove('project-context-pressing');
    };

    el.addEventListener('touchstart', (e) => {
      if (!e.touches || e.touches.length !== 1) {
        clearPressTimers();
        return;
      }
      const touch = e.touches[0];
      startX = touch.clientX;
      startY = touch.clientY;
      clearPressTimers();

      pressAnimTimer = setTimeout(() => {
        el.classList.add('project-context-pressing');
      }, 110);

      pressTimer = setTimeout(() => {
        el.classList.remove('project-context-pressing');
        el.dataset.suppressNextClickUntil = String(Date.now() + 450);
        hapticFeedback();
        openProjectContextMenu(repoFullName, startX, startY);
        pressTimer = null;
      }, 460);
    }, { passive: true });

    el.addEventListener('touchmove', (e) => {
      if (!pressTimer || !e.touches || e.touches.length !== 1) return;
      const touch = e.touches[0];
      if (Math.abs(touch.clientX - startX) > 10 || Math.abs(touch.clientY - startY) > 10) {
        clearPressTimers();
      }
    }, { passive: true });

    el.addEventListener('touchend', clearPressTimers, { passive: true });
    el.addEventListener('touchcancel', clearPressTimers, { passive: true });
  }

  function setTaskStatus(taskId, newStatus) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;
    task.statusRaw = newStatus;
    task.updatedAt = new Date().toISOString();
    saveLocalState();
    renderApp();
    hapticFeedback();
    pushTaskStatusToGitHub(task);
    triggerAutoSync(300);
    showToast(`Status updated to ${STATUS_MAP[newStatus]?.label || newStatus}`);
  }

  function setTaskPriority(taskId, newPriority) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;
    task.priorityRaw = newPriority;
    task.updatedAt = new Date().toISOString();
    saveLocalState();
    renderApp();
    hapticFeedback();
    triggerAutoSync(300);
    showToast(`Priority updated to ${PRIORITY_MAP[newPriority]?.label || newPriority}`);
  }

  function attachTaskCardEventListeners() {
    attachLinearTaskRowListeners();
  }

  // --- Linear Kanban View Builder (Board View) ---
  const KANBAN_COLUMNS_DEF = [
    { status: 'pending', label: 'Pending', icon: PICKER_ICONS.pending, color: 'var(--apple-orange)', countClass: 'pending' },
    { status: 'inProgress', label: 'In Progress', icon: PICKER_ICONS.inProgress, color: 'var(--accent-blue)', countClass: 'inProgress' },
    { status: 'completed', label: 'Completed', icon: PICKER_ICONS.completed, color: 'var(--apple-green)', countClass: 'completed' },
    { status: 'cancelled', label: 'Cancelled', icon: PICKER_ICONS.cancelled, color: 'var(--text-muted)', countClass: 'cancelled' }
  ];

  function renderKanbanBoard(repoFilter) {
    const query = (state.filters.search || '').trim().toLowerCase();
    const catFilter = state.filters.category;
    const projectFilter = repoFilter || (state.filters.project !== 'all' ? state.filters.project : null);

    const baseTasks = state.tasks.filter((t) => {
      if (t.isTriage) return false;
      if (!isTaskVisibleForActiveAccounts(t)) return false;
      if (projectFilter && projectFilter !== 'all' && t.repoFullName !== projectFilter) {
        return false;
      }
      if (catFilter !== 'all' && t.categoryRaw !== catFilter) {
        return false;
      }
      if (query) {
        const titleMatch = (t.title || '').toLowerCase().includes(query);
        const detailsMatch = (t.taskDetails || '').toLowerCase().includes(query);
        const repoMatch = (t.repoFullName || '').toLowerCase().includes(query);
        const issueMatch = t.gitHubIssueNumber && String(t.gitHubIssueNumber).includes(query.replace('#', ''));
        if (!titleMatch && !detailsMatch && !repoMatch && !issueMatch) return false;
      }
      return true;
    });

    return KANBAN_COLUMNS_DEF.map((col) => {
      const colTasks = baseTasks
        .filter((t) => t.statusRaw === col.status)
        .sort((a, b) => new Date(b.updatedAt || 0) - new Date(a.updatedAt || 0));

      const cardsHtml = colTasks.length > 0
        ? colTasks.map((t) => renderKanbanCard(t)).join('')
        : `
          <div class="kanban-empty-dropzone">
            <span class="empty-dropzone-icon">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" style="opacity: 0.45;">
                <rect x="3" y="3" width="18" height="18" rx="2" stroke-dasharray="3 3"></rect>
              </svg>
            </span>
            <span class="empty-dropzone-text">No tasks</span>
          </div>
        `;

      return `
        <div class="kanban-column" data-status="${col.status}" id="kanban-col-${col.status}">
          <div class="kanban-col-header">
            <div class="kanban-col-header-left">
              <span class="kanban-col-icon" style="color: ${col.color};">
                ${col.icon}
              </span>
              <span class="kanban-col-title">${col.label}</span>
              <span class="kanban-col-count ${col.countClass}">${colTasks.length}</span>
            </div>
            <div class="kanban-col-header-right">
              <button type="button" class="kanban-col-add-btn" data-status="${col.status}" title="Add task to ${col.label}" aria-label="Add task to ${col.label}">
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>
              </button>
            </div>
          </div>

          <div class="kanban-cards-list" data-status="${col.status}">
            ${cardsHtml}
          </div>
        </div>
      `;
    }).join('');
  }

  function renderKanbanCard(task) {
    const isCompleted = task.statusRaw === 'completed';
    const isCancelled = task.statusRaw === 'cancelled';
    const isOverdue = isTaskOverdue(task);
    const slaUrgent = isTaskSlaUrgent(task);

    const cat = CATEGORY_MAP[task.categoryRaw] || { label: 'Task', color: 'var(--text-muted)' };
    const prio = PRIORITY_MAP[task.priorityRaw] || { label: 'Medium', color: 'var(--text-muted)' };

    const identifier = task.identifier || (task.gitHubIssueNumber ? `ISSUE-${task.gitHubIssueNumber}` : '');
    const issueTag = identifier
      ? `<span class="kanban-card-identifier" data-copy-branch="${task.id}" title="Issue ${escapeHtml(identifier)} • Click to copy Git branch">
           <span>${escapeHtml(identifier)}</span>
         </span>`
      : '';
    const ghIssuePill = renderGitHubIssueBadgeHtml(task);
    const ghLabelsHtml = renderGitHubLabelsHtml(task, 2);
    const ghCommentsHtml = (typeof task.gitHubCommentsCount === 'number' && task.gitHubCommentsCount > 0)
      ? `<span class="gh-comments-badge" title="${task.gitHubCommentsCount} GitHub comments">${GITHUB_ISSUE_ICONS.comments}<span>${task.gitHubCommentsCount}</span></span>`
      : '';

    const repoShort = task.repoFullName ? (task.repoFullName.includes('/') ? task.repoFullName.split('/')[1] : task.repoFullName) : 'Local';
    const branchCmd = getGitBranchCommand(task);

    return `
      <article class="kanban-task-card status-${task.statusRaw}" draggable="true" data-task-id="${task.id}" data-status="${task.statusRaw}" tabindex="0" role="button" aria-label="${escapeHtml(task.title)}">
        <div class="kanban-card-header">
          <div class="kanban-card-badges">
            ${slaUrgent ? `<span class="sla-pulse-wrapper" title="SLA Alert: Urgent deadline in <24h"><span class="sla-pulse-dot"></span></span>` : ''}
            ${issueTag}
            ${ghIssuePill}
            <span class="kanban-category-badge cat-${task.categoryRaw}">
              ${cat.iconSvg ? `<span class="cat-icon" style="color: ${cat.color};">${cat.iconSvg}</span>` : ''}
              <span>${cat.label}</span>
            </span>
          </div>
          <span class="kanban-priority-badge prio-${task.priorityRaw}" title="Priority: ${prio.label}" style="color: ${prio.color};">
            ${prio.iconSvg || ''}
          </span>
        </div>

        <div class="kanban-card-title ${isCompleted ? 'completed-text' : ''} ${isCancelled ? 'cancelled-text' : ''}">
          ${escapeHtml(task.title)}
        </div>

        ${task.taskDetails ? `<div class="kanban-card-excerpt">${escapeHtml(task.taskDetails)}</div>` : ''}
        ${ghLabelsHtml ? `<div style="display: flex; flex-wrap: wrap; gap: 4px; margin-bottom: 6px;">${ghLabelsHtml}</div>` : ''}

        <div class="kanban-card-footer">
          <span class="kanban-repo-tag" title="Project: ${escapeHtml(task.repoFullName || 'Local')}">
            <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>
            <span>${escapeHtml(repoShort)}</span>
          </span>
          ${ghCommentsHtml}
          <button type="button" class="kanban-copy-branch-btn" data-copy-branch="${task.id}" title="Copy Git Branch: ${escapeHtml(branchCmd)}" aria-label="Copy Git Branch">
            <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="6" y1="3" x2="6" y2="15"></line><circle cx="18" cy="6" r="3"></circle><circle cx="6" cy="18" r="3"></circle><path d="M18 9a9 9 0 0 1-9 9"></path></svg>
            <span class="branch-btn-label">Branch</span>
          </button>
          ${isOverdue ? `
            <span class="linear-task-date is-overdue" style="padding: 2px 6px; font-size: 10px;" title="Overdue: ${task.dueDate}">
              <svg class="overdue-warning-icon" width="10" height="10" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="6" stroke="currentColor" stroke-width="1.6"/><path d="M8 5v3.5M8 11h.01" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/></svg>
              <span class="overdue-tag">Overdue</span>
            </span>
          ` : `<span class="kanban-card-time">${formatRelativeTime(task.updatedAt)}</span>`}
        </div>
      </article>
    `;
  }

  function attachKanbanEventListeners(repoFullName) {
    // Quick Add Button on column headers
    document.querySelectorAll('.kanban-col-add-btn').forEach((btn) => {
      btn.addEventListener('click', (e) => {
        e.stopPropagation();
        const status = btn.getAttribute('data-status') || 'pending';
        openNewTaskModal(status);
      });
    });

    let draggedTaskId = null;
    let ignoreNextClick = false;

    // Kanban Task Cards: Drag Start, Drag End & Click
    document.querySelectorAll('.kanban-task-card').forEach((card) => {
      const taskId = card.getAttribute('data-task-id');

      // Click to edit
      card.addEventListener('click', (e) => {
        if (e.target.closest('[data-stop-row-click]')) return;
        if (e.target.closest('[data-copy-branch]')) {
          e.stopPropagation();
          const task = state.tasks.find((t) => t.id === taskId);
          if (task) copyGitBranch(task, e.target.closest('[data-copy-branch]'));
          return;
        }
        if (ignoreNextClick || card.classList.contains('is-dragging')) return;
        openEditModal(taskId);
      });

      // HTML5 Desktop Drag
      card.addEventListener('dragstart', (e) => {
        draggedTaskId = taskId;
        e.dataTransfer.setData('text/plain', taskId);
        e.dataTransfer.effectAllowed = 'move';
        card.classList.add('is-dragging');
      });

      card.addEventListener('dragend', () => {
        card.classList.remove('is-dragging');
        draggedTaskId = null;
        document.querySelectorAll('.kanban-column').forEach((col) => col.classList.remove('drag-over'));
      });

      // Mobile Touch Drag Support
      let touchStartX = 0;
      let touchStartY = 0;
      let touchMoved = false;

      card.addEventListener('touchstart', (e) => {
        if (e.touches.length !== 1) return;
        touchStartX = e.touches[0].clientX;
        touchStartY = e.touches[0].clientY;
        touchMoved = false;
      }, { passive: true });

      card.addEventListener('touchmove', (e) => {
        if (e.touches.length !== 1) return;
        const touch = e.touches[0];
        const dx = touch.clientX - touchStartX;
        const dy = touch.clientY - touchStartY;

        if (Math.abs(dx) > 15 || Math.abs(dy) > 15) {
          touchMoved = true;
          card.classList.add('is-dragging');

          const elemBelow = document.elementFromPoint(touch.clientX, touch.clientY);
          const targetCol = elemBelow?.closest('.kanban-column');
          document.querySelectorAll('.kanban-column').forEach((col) => {
            col.classList.toggle('drag-over', col === targetCol);
          });
        }
      }, { passive: true });

      card.addEventListener('touchend', (e) => {
        card.classList.remove('is-dragging');
        document.querySelectorAll('.kanban-column').forEach((col) => col.classList.remove('drag-over'));

        if (touchMoved) {
          ignoreNextClick = true;
          setTimeout(() => { ignoreNextClick = false; }, 250);

          if (e.changedTouches && e.changedTouches.length > 0) {
            const touch = e.changedTouches[0];
            const elemBelow = document.elementFromPoint(touch.clientX, touch.clientY);
            const targetCol = elemBelow?.closest('.kanban-column');
            if (targetCol) {
              const targetStatus = targetCol.getAttribute('data-status');
              if (targetStatus) {
                moveTaskToStatus(taskId, targetStatus);
              }
            }
          }
        }
        touchMoved = false;
      });
    });

    // Dropzone Listeners on Columns
    document.querySelectorAll('.kanban-column').forEach((column) => {
      const colStatus = column.getAttribute('data-status');

      column.addEventListener('dragover', (e) => {
        e.preventDefault();
        e.dataTransfer.dropEffect = 'move';
        column.classList.add('drag-over');
      });

      column.addEventListener('dragleave', (e) => {
        if (!column.contains(e.relatedTarget)) {
          column.classList.remove('drag-over');
        }
      });

      column.addEventListener('drop', (e) => {
        e.preventDefault();
        column.classList.remove('drag-over');
        const taskId = e.dataTransfer.getData('text/plain') || draggedTaskId;
        if (!taskId || !colStatus) return;

        moveTaskToStatus(taskId, colStatus);
      });
    });
  }

  function updateAppBadges() {
    const allTasksBadge = document.getElementById('sidebar-badge-all-tasks');
    if (allTasksBadge) {
      allTasksBadge.textContent = state.tasks.filter((t) => !t.isTriage && isTaskVisibleForActiveAccounts(t)).length;
    }
    const triageBadge = document.getElementById('sidebar-badge-triage');
    if (triageBadge) {
      const triageCount = getTriageTasks().length;
      if (triageCount > 0) {
        triageBadge.textContent = triageCount;
        triageBadge.style.display = 'inline-flex';
        triageBadge.className = 'sidebar-badge triage-badge pending';
      } else {
        triageBadge.textContent = '0';
        triageBadge.style.display = 'none';
        triageBadge.className = 'sidebar-badge calm-zero';
      }
    }
    const cyclesBadge = document.getElementById('sidebar-badge-cycles');
    if (cyclesBadge) {
      const currentCycle = getCurrentCycle();
      cyclesBadge.textContent = currentCycle ? currentCycle.name : 'Cycle 1';
    }
  }

  // --- Navigation Actions ---
  function selectFolder(folderId) {
    state.sidebarSelection = { type: 'folder', folderId };
    state.mobileNavLevel = 'detail';
    saveLocalState();
    renderApp();
    if (folderId === GITHUB_FOLDER_ID && hasConnectedGitHubAccount()) {
      syncAllLinkedGitHubIssues({ showToast: false, force: false });
    }
  }

  function selectProject(repoFullName) {
    state.sidebarSelection = { type: 'project', repoFullName };
    state.mobileNavLevel = 'detail';
    saveLocalState();
    renderApp();
    if (repoFullName && !repoFullName.startsWith('local/') && hasConnectedGitHubAccount()) {
      syncGitHubIssuesForRepo(repoFullName, { showToast: false, force: false });
    }
  }

  function selectView(viewType) {
    let normalized = viewType;
    if (viewType === 'all-tasks') normalized = 'allTasks';
    if (viewType === 'github-hub') normalized = 'githubHub';
    if (viewType === 'insights') normalized = 'insights';
    if (viewType === 'roadmaps') normalized = 'roadmaps';
    if (viewType === 'triage') normalized = 'triage';
    if (viewType === 'cycles') normalized = 'cycles';
    state.sidebarSelection = {
      type: normalized,
      activeCycleTab: (state.sidebarSelection && state.sidebarSelection.activeCycleTab) || 'current'
    };
    state.mobileNavLevel = 'detail';
    saveLocalState();
    renderApp();
    if (normalized === 'roadmaps') {
      state.roadmapScrollLeft = null;
      try { ensureGitHubRepoCreationDates(); } catch (e) {}
    }
  }

  // --- Apple HIG Custom Pickers (Category, Priority, Status) ---
  function setPickerValue(inputId, value) {
    const hiddenInput = document.getElementById(inputId);
    if (!hiddenInput) return;

    const normalizedValue = (value || '').trim();
    hiddenInput.value = normalizedValue;
    const wrapper = hiddenInput.closest('.apple-picker-wrapper');
    if (!wrapper) return;

    const options = wrapper.querySelectorAll('.apple-picker-option');
    let matchedOption = null;

    options.forEach((opt) => {
      const optVal = opt.getAttribute('data-value');
      const isMatch = optVal.toLowerCase() === normalizedValue.toLowerCase();
      opt.classList.toggle('selected', isMatch);
      if (isMatch) matchedOption = opt;
    });

    if (matchedOption) {
      const triggerIcon = wrapper.querySelector('.apple-picker-icon');
      const triggerLabel = wrapper.querySelector('.apple-picker-label');
      const optionIcon = matchedOption.querySelector('.option-icon');
      const optionLabel = matchedOption.querySelector('.option-label');

      if (triggerIcon && optionIcon) {
        triggerIcon.innerHTML = optionIcon.innerHTML;
        triggerIcon.style.color = optionIcon.style.color;
      }
      if (triggerLabel && optionLabel) {
        triggerLabel.textContent = optionLabel.textContent;
      }
    }
  }

  function initCustomPickers() {
    document.querySelectorAll('.apple-picker-wrapper').forEach((wrapper) => {
      const trigger = wrapper.querySelector('.apple-picker-trigger');
      const dropdown = wrapper.querySelector('.apple-picker-dropdown');
      const hiddenInput = wrapper.querySelector('input[type="hidden"]');
      if (!trigger || !dropdown || !hiddenInput) return;

      // Click trigger toggles dropdown
      trigger.onclick = (e) => {
        e.preventDefault();
        e.stopPropagation();
        const isOpen = wrapper.classList.contains('open');

        // Close all other open pickers
        document.querySelectorAll('.apple-picker-wrapper.open').forEach((w) => {
          if (w !== wrapper) w.classList.remove('open');
        });

        wrapper.classList.toggle('open', !isOpen);
      };

      // Click option with event delegation for static & dynamic options
      dropdown.onclick = (e) => {
        const option = e.target.closest('.apple-picker-option');
        if (!option) return;
        e.preventDefault();
        e.stopPropagation();
        const val = option.getAttribute('data-value');
        setPickerValue(hiddenInput.id, val);
        wrapper.classList.remove('open');
        hiddenInput.dispatchEvent(new Event('change', { bubbles: true }));
      };
    });

    // Global listener to close pickers on outside click
    document.addEventListener('click', (e) => {
      if (!e.target.closest('.apple-picker-wrapper')) {
        document.querySelectorAll('.apple-picker-wrapper.open').forEach((w) => w.classList.remove('open'));
      }
    });
  }

  function populateProjectPicker(inputId, selectedValue) {
    const hiddenInput = document.getElementById(inputId);
    if (!hiddenInput) return;
    const wrapper = hiddenInput.closest('.apple-picker-wrapper');
    if (!wrapper) return;
    const dropdown = wrapper.querySelector('.apple-picker-dropdown');
    if (!dropdown) return;

    const projects = getAccessibleProjects();
    const activeVal = selectedValue || getActiveOrFirstRepoName();

    dropdown.innerHTML = projects.map((p) => {
      const isSelected = p.fullName === activeVal;
      const iconSvg = p.isLocal
        ? `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M4 20h16a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.93a2 2 0 0 1-1.66-.9l-.82-1.2A2 2 0 0 0 7.93 3H4a2 2 0 0 0-2 2v13c0 1.1.9 2 2 2Z"/></svg>`
        : `<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2C6.477 2 2 6.484 2 12.017c0 4.425 2.865 8.18 6.839 9.504.5.092.682-.217.682-.483 0-.237-.008-.868-.013-1.703-2.782.605-3.369-1.343-3.369-1.343-.454-1.158-1.11-1.466-1.11-1.466-.908-.62.069-.608.069-.608 1.003.07 1.53 1.032 1.53 1.032.892 1.53 2.341 1.088 2.91.832.092-.647.35-1.088.636-1.338-2.22-.253-4.555-1.113-4.555-4.951 0-1.093.39-1.988 1.029-2.688-.103-.253-.446-1.272.098-2.65 0 0 .84-.27 2.75 1.026A9.564 9.564 0 0112 6.844c.85.004 1.705.115 2.504.337 1.909-1.296 2.747-1.027 2.747-1.027.546 1.379.202 2.398.1 2.651.64.7 1.028 1.595 1.028 2.688 0 3.848-2.339 4.695-4.566 4.943.359.309.678.92.678 1.855 0 1.338-.012 2.419-.012 2.747 0 .268.18.58.688.482A10.019 10.019 0 0022 12.017C22 6.484 17.522 2 12 2z"/></svg>`;
      const iconColor = p.isLocal ? 'var(--apple-orange)' : 'var(--text-secondary)';
      return `
        <div class="apple-picker-option ${isSelected ? 'selected' : ''}" data-value="${escapeHtml(p.fullName)}" role="option">
          <span class="option-icon" style="color: ${iconColor};">${iconSvg}</span>
          <span class="option-label">${escapeHtml(p.name)}</span>
          <svg class="option-check" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
        </div>
      `;
    }).join('');

    setPickerValue(inputId, activeVal);
  }

  // =====================================================================
  // LINEAR AI FEATURES: DUPLICATE DETECTION & AUTO-BREAKDOWN (/human-ui-enforcer)
  // =====================================================================

  let duplicateCheckTimer = null;
  let activeDuplicateTaskId = null;
  let duplicateDismissedForTitle = null;

  function levenshteinDistance(s1, s2) {
    const m = s1.length;
    const n = s2.length;
    const dp = Array.from({ length: m + 1 }, () => new Array(n + 1).fill(0));

    for (let i = 0; i <= m; i++) dp[i][0] = i;
    for (let j = 0; j <= n; j++) dp[0][j] = j;

    for (let i = 1; i <= m; i++) {
      for (let j = 1; j <= n; j++) {
        if (s1[i - 1] === s2[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1];
        } else {
          dp[i][j] = 1 + Math.min(dp[i - 1][j], dp[i][j - 1], dp[i - 1][j - 1]);
        }
      }
    }
    return dp[m][n];
  }

  function findSimilarTask(rawTitle) {
    if (!rawTitle || typeof rawTitle !== 'string') return null;
    const title = rawTitle.trim().toLowerCase();
    if (title.length < 3) return null;

    const STOPWORDS = new Set([
      'the', 'a', 'an', 'and', 'or', 'to', 'in', 'on', 'at', 'by', 'for', 'with', 'about', 'of', 'from',
      'is', 'are', 'was', 'were', 'be', 'been', 'have', 'has', 'had', 'do', 'does', 'did',
      'το', 'τα', 'τη', 'την', 'τον', 'τους', 'των', 'και', 'κι', 'σε', 'στο', 'στη', 'στην', 'στον', 'στους',
      'να', 'για', 'με', 'από', 'είναι', 'πως', 'που'
    ]);

    function tokenize(str) {
      return str
        .toLowerCase()
        .replace(/[^\p{L}\p{N}\s]/gu, ' ')
        .split(/\s+/)
        .filter(w => w.length > 1 && !STOPWORDS.has(w));
    }

    const currentTokens = tokenize(title);

    let bestMatch = null;
    let highestScore = 0;

    for (const task of state.tasks) {
      if (!task || !task.title) continue;
      const otherTitle = task.title.trim().toLowerCase();

      // 1. Exact match
      if (title === otherTitle) {
        return { task, score: 1.0, reason: 'exact' };
      }

      // 2. Substring match
      if (title.length >= 4 && (otherTitle.includes(title) || (title.includes(otherTitle) && otherTitle.length >= 4))) {
        const score = Math.min(title.length, otherTitle.length) / Math.max(title.length, otherTitle.length);
        if (score > 0.45 && score > highestScore) {
          highestScore = score;
          bestMatch = { task, score, reason: 'substring' };
        }
      }

      // 3. Token overlap (Jaccard similarity on significant tokens)
      const otherTokens = tokenize(otherTitle);
      if (currentTokens.length > 0 && otherTokens.length > 0) {
        const intersection = currentTokens.filter(t => otherTokens.includes(t));
        const union = new Set([...currentTokens, ...otherTokens]);
        const jaccard = intersection.length / union.size;

        if (intersection.length >= 2 || (currentTokens.length <= 2 && intersection.length === currentTokens.length && intersection.length >= 1)) {
          if (jaccard > 0.35 && jaccard > highestScore) {
            highestScore = jaccard;
            bestMatch = { task, score: jaccard, reason: 'tokens' };
          }
        }
      }

      // 4. Normalized Levenshtein similarity for typos
      if (title.length >= 5 && otherTitle.length >= 5 && Math.abs(title.length - otherTitle.length) <= 3) {
        const dist = levenshteinDistance(title, otherTitle);
        const maxLen = Math.max(title.length, otherTitle.length);
        const sim = 1 - (dist / maxLen);
        if (sim >= 0.72 && sim > highestScore) {
          highestScore = sim;
          bestMatch = { task, score: sim, reason: 'levenshtein' };
        }
      }
    }

    return highestScore >= 0.38 ? bestMatch : null;
  }

  function checkDuplicateTask() {
    clearTimeout(duplicateCheckTimer);
    duplicateCheckTimer = setTimeout(() => {
      const titleInput = document.getElementById('new-task-title');
      const hint = document.getElementById('new-task-duplicate-hint');
      const titleEl = document.getElementById('duplicate-hint-title');
      if (!titleInput || !hint) return;

      const raw = titleInput.value.trim();
      if (raw.length < 3 || raw === duplicateDismissedForTitle) {
        hint.style.display = 'none';
        activeDuplicateTaskId = null;
        return;
      }

      const match = findSimilarTask(raw);
      if (match && match.task) {
        activeDuplicateTaskId = match.task.id;
        if (titleEl) {
          titleEl.textContent = match.task.title;
          titleEl.title = `Project: ${match.task.repoFullName || 'Personal'} • Status: ${match.task.statusRaw || 'Pending'}`;
        }
        hint.style.display = 'flex';
      } else {
        hint.style.display = 'none';
        activeDuplicateTaskId = null;
      }
    }, 180);
  }

  function generateSubtasksForTitle(title, category = 'feature') {
    if (!title || typeof title !== 'string') return [];
    const t = title.trim();
    const tLower = t.toLowerCase();

    // Check if title is in Greek
    const isGreek = /[\u0370-\u03FF\u1F00-\u1FFF]/.test(t);

    if (isGreek) {
      if (/bug|σφαλμ|λαθοσ|error|crash|fix|διορθωσ|επισκευ/.test(tLower)) {
        return [
          `- [ ] Αναπαραγωγή του σφάλματος και καταγραφή βημάτων αποτυχίας`,
          `- [ ] Εντοπισμός της βασικής αιτίας (root cause) στον κώδικα`,
          `- [ ] Υλοποίηση στοχευμένης διόρθωσης με nil-safety και edge cases`,
          `- [ ] Προσθήκη δοκιμών παλινδρόμησης (regression tests)`,
          `- [ ] Επαλήθευση επίλυσης σε πραγματικό περιβάλλον`
        ];
      } else if (/auth|login|signin|συνδεσ|εισοδ|χρηστ|προφιλ|token|κωδικ/.test(tLower)) {
        return [
          `- [ ] Έλεγχος ροής αυθεντικοποίησης και ασφάλειας διαπιστευτηρίων`,
          `- [ ] Υλοποίηση ανανέωσης token και χειρισμού λήξης συνεδρίας`,
          `- [ ] Επικύρωση πεδίων εισόδου και προστασία από rate limiting`,
          `- [ ] Χειρισμός αποσύνδεσης και εκκαθάριση τοπικών δεδομένων`,
          `- [ ] Επαλήθευση συμπεριφοράς σε offline κατάσταση`
        ];
      } else if (/ui|σχεδιασμ|εμφανισ|dark|light|theme|στυλ|layout|css|view|modal|drawer|panel/.test(tLower)) {
        return [
          `- [ ] Σχεδιασμός responsive διάταξης κατά τα πρότυπα Apple & Linear HIG`,
          `- [ ] Υποστήριξη Dark και Light θεμάτων με σωστή αντίθεση χρωμάτων`,
          `- [ ] Προσθήκη ομαλών μεταβάσεων και hover micro-interactions`,
          `- [ ] Έλεγχος εμφάνισης σε desktop split view και mobile οθόνες`,
          `- [ ] Τελικός έλεγχος touch ergonomics και visual fidelity`
        ];
      } else if (/api|endpoint|backend|fetch|server|βαση|database|sync|συγχρονισμ|firebase/.test(tLower)) {
        return [
          `- [ ] Ορισμός προδιαγραφών αιτημάτων και αποκρίσεων (JSON schema)`,
          `- [ ] Υλοποίηση κλήσεων δικτύου με error handling και retry backoff`,
          `- [ ] Επικύρωση δεδομένων και ασφαλής αποθήκευση στο τοπικό state`,
          `- [ ] Έλεγχος συγχρονισμού σε πραγματικό χρόνο και offline λειτουργία`
        ];
      } else if (/export|import|εξαγωγ|εισαγωγ|pdf|markdown|llm|ai|prompt/.test(tLower)) {
        return [
          `- [ ] Καθορισμός δομής και μορφοποίησης των δεδομένων εξαγωγής`,
          `- [ ] Υλοποίηση μηχανισμού αντιγραφής/λήψης με 1 κλικ`,
          `- [ ] Χειρισμός μεγάλων αρχείων και ειδικών χαρακτήρων`,
          `- [ ] Έλεγχος συμβατότητας με εξωτερικά εργαλεία (LLMs, PDF viewers)`
        ];
      } else {
        return [
          `- [ ] Ανάλυση τεχνικών απαιτήσεων και σχεδιασμός αρχιτεκτονικής`,
          `- [ ] Υλοποίηση βασικής λειτουργικότητας για «${t}»`,
          `- [ ] Χειρισμός οριακών περιπτώσεων (edge cases & validation)`,
          `- [ ] Ενσωμάτωση με τα υπάρχοντα μοντέλα δεδομένων και UI`,
          `- [ ] Τελικός έλεγχος και επιβεβαίωση ορθής λειτουργίας`
        ];
      }
    }

    // English language generation
    if (/bug|error|crash|fix|fail|issue|leak|broken|exception/.test(tLower) || category === 'bug' || category === 'fix') {
      return [
        `- [ ] Reproduce root cause with isolated test case`,
        `- [ ] Implement targeted fix preventing regressions`,
        `- [ ] Verify nil-safety and boundary condition handling`,
        `- [ ] Add automated regression test to lock behavior`,
        `- [ ] Verify cross-platform build across macOS and iOS`
      ];
    } else if (/auth|login|signin|signup|oauth|token|session|jwt|credential|user|account/.test(tLower)) {
      return [
        `- [ ] Design authentication flow and input validation rules`,
        `- [ ] Implement secure credentials handling and token persistence`,
        `- [ ] Handle session expiration, silent refresh, and logout cleanup`,
        `- [ ] Handle edge cases (rate limiting, network timeout, invalid tokens)`,
        `- [ ] Write end-to-end integration and security test cases`
      ];
    } else if (/ui|design|layout|css|theme|dark|light|modal|drawer|panel|view|screen|header|footer|split/.test(tLower)) {
      return [
        `- [ ] Structure responsive layout adhering to Apple & Linear HIG`,
        `- [ ] Ensure high-contrast support for Light, Dark, and System themes`,
        `- [ ] Add fluid micro-interactions, active states, and hover transitions`,
        `- [ ] Test across desktop split view and mobile navigation viewports`,
        `- [ ] Verify zero visual regressions and optimal touch ergonomics`
      ];
    } else if (/api|endpoint|backend|fetch|sync|rtdb|firebase|rest|database|cache|network/.test(tLower)) {
      return [
        `- [ ] Define endpoint request and response payload schemas`,
        `- [ ] Implement network request layer with optimistic caching`,
        `- [ ] Handle offline state, timeouts, and HTTP retry backoff`,
        `- [ ] Add schema validation and defensive error parsing`,
        `- [ ] Verify real-time bi-directional synchronization`
      ];
    } else if (/perf|optimize|refactor|speed|memory|clean|benchmark/.test(tLower)) {
      return [
        `- [ ] Profile bottlenecks and establish execution performance baseline`,
        `- [ ] Refactor redundant logic into modular, single-responsibility services`,
        `- [ ] Eliminate memory leaks and unnecessary re-renders`,
        `- [ ] Ensure zero regressions to existing API contracts`,
        `- [ ] Benchmark results against baseline to confirm latency drop`
      ];
    } else if (/export|markdown|prompt|llm|ai|summary|context/.test(tLower)) {
      return [
        `- [ ] Define export payload schema and formatting guidelines`,
        `- [ ] Implement 1-click clipboard formatting and file download pipeline`,
        `- [ ] Validate multi-model output formatting (Claude, ChatGPT)`,
        `- [ ] Add user toggle controls for sensitive metadata masking`
      ];
    } else {
      return [
        `- [ ] Scope technical requirements and data model dependencies`,
        `- [ ] Implement core functionality for ${t}`,
        `- [ ] Handle input validation, edge cases, and error states`,
        `- [ ] Integrate with existing state and local persistence layers`,
        `- [ ] Conduct quality review and verify cross-platform parity`
      ];
    }
  }

  // --- Modals Management ---
  function openNewTaskModal(defaultStatus, defaultCycleId, defaultRepoFullName) {
    const modal = document.getElementById('new-task-modal');
    if (!modal) return;

    const initialStatus = (typeof defaultStatus === 'string' && ['pending', 'inProgress', 'completed', 'cancelled'].includes(defaultStatus))
      ? defaultStatus
      : 'pending';

    document.getElementById('new-task-title').value = '';
    document.getElementById('new-task-details').value = '';

    // Reset AI duplicate hint
    const dupHint = document.getElementById('new-task-duplicate-hint');
    if (dupHint) dupHint.style.display = 'none';
    activeDuplicateTaskId = null;
    duplicateDismissedForTitle = null;

    const activeProject = (typeof defaultRepoFullName === 'string' && defaultRepoFullName)
      ? defaultRepoFullName
      : getActiveOrFirstRepoName();
    populateProjectPicker('new-task-project', activeProject);

    const currentCycle = getCurrentCycle();
    const cycleVal = defaultCycleId !== undefined ? defaultCycleId : (currentCycle ? currentCycle.id : '');
    populateCyclePicker('new-task-cycle', cycleVal);

    setPickerValue('new-task-category', 'feature');
    setPickerValue('new-task-priority', 'low');
    setPickerValue('new-task-status', initialStatus);

    modal.classList.add('visible');
    setTimeout(() => {
      document.getElementById('new-task-title')?.focus();
    }, 80);
  }

  function openNewProjectModal() {
    const modal = document.getElementById('new-project-modal');
    if (!modal) return;

    document.getElementById('new-project-name').value = '';
    document.getElementById('new-project-desc').value = '';
    document.getElementById('new-project-is-local').checked = true;

    const select = document.getElementById('new-project-folder');
    if (select) {
      select.innerHTML = state.folders
        .map((f) => `<option value="${f.id}" ${state.sidebarSelection && state.sidebarSelection.folderId === f.id ? 'selected' : ''}>${escapeHtml(f.name)}</option>`)
        .join('');
    }

    modal.classList.add('visible');
    setTimeout(() => {
      document.getElementById('new-project-name')?.focus();
    }, 100);
  }

  function openNewFolderModal() {
    const modal = document.getElementById('new-folder-modal');
    if (!modal) return;

    document.getElementById('new-folder-name').value = '';
    modal.classList.add('visible');
    setTimeout(() => {
      document.getElementById('new-folder-name')?.focus();
    }, 100);
  }

  // =====================================================================
  // LINEAR TASK DETAIL SLIDE-OVER DRAWER ENGINE (linear.app Standard)
  // =====================================================================

  function autoResizeDrawerTitle() {
    const el = document.getElementById('edit-task-title');
    if (!el) return;
    el.style.height = 'auto';
    el.style.height = `${Math.max(34, el.scrollHeight)}px`;
  }

  function formatInlineMarkdown(text) {
    let s = escapeHtml(text);
    s = s.replace(/`([^`]+)`/g, '<code>$1</code>');
    s = s.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
    s = s.replace(/(^|[^\*])\*([^*]+)\*([^\*]|$)/g, '$1<em>$2</em>$3');
    s = s.replace(/~~([^~]+)~~/g, '<del>$1</del>');
    s = s.replace(/\[([^\]]+)\]\((https?:\/\/[^\s\)]+)\)/g, '<a href="$2" target="_blank" rel="noopener noreferrer">$1</a>');
    return s;
  }

  function renderMarkdown(raw) {
    if (!raw || !raw.trim()) {
      return '<p class="drawer-md-empty">No description provided. Click <strong>Write</strong> to add notes or checklists.</p>';
    }

    const lines = raw.split('\n');
    const html = [];
    let inCode = false;
    let codeBuffer = [];
    let inUl = false;
    let inOl = false;

    function closeLists() {
      if (inUl) { html.push('</ul>'); inUl = false; }
      if (inOl) { html.push('</ol>'); inOl = false; }
    }

    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];

      // Code blocks
      if (line.trim().startsWith('```')) {
        if (inCode) {
          html.push('<pre><code>' + escapeHtml(codeBuffer.join('\n')) + '</code></pre>');
          codeBuffer = [];
          inCode = false;
        } else {
          closeLists();
          inCode = true;
        }
        continue;
      }
      if (inCode) {
        codeBuffer.push(line);
        continue;
      }

      // Interactive checklist item: - [ ] or - [x]
      const checkMatch = line.match(/^\s*[-*]\s+\[([ xX])\]\s*(.*)$/);
      if (checkMatch) {
        closeLists();
        const isChecked = checkMatch[1].toLowerCase() === 'x';
        const itemText = checkMatch[2];
        html.push(
          `<div class="md-task-item" data-line-idx="${i}">` +
          `<input type="checkbox" class="md-task-checkbox" ${isChecked ? 'checked' : ''} data-line-idx="${i}" aria-label="Checklist item">` +
          `<span class="md-task-text ${isChecked ? 'is-checked' : ''}">${formatInlineMarkdown(itemText)}</span>` +
          `</div>`
        );
        continue;
      }

      // Unordered list
      const ulMatch = line.match(/^\s*[-*]\s+(.*)$/);
      if (ulMatch) {
        if (inOl) { html.push('</ol>'); inOl = false; }
        if (!inUl) { html.push('<ul>'); inUl = true; }
        html.push(`<li>${formatInlineMarkdown(ulMatch[1])}</li>`);
        continue;
      }

      // Ordered list
      const olMatch = line.match(/^\s*\d+\.\s+(.*)$/);
      if (olMatch) {
        if (inUl) { html.push('</ul>'); inUl = false; }
        if (!inOl) { html.push('<ol>'); inOl = true; }
        html.push(`<li>${formatInlineMarkdown(olMatch[1])}</li>`);
        continue;
      }

      closeLists();

      if (!line.trim()) continue;

      if (/^(?:---|\*\*\*|___)\s*$/.test(line.trim())) {
        html.push('<hr>');
        continue;
      }

      if (line.startsWith('### ')) {
        html.push(`<h3>${formatInlineMarkdown(line.slice(4))}</h3>`);
        continue;
      }
      if (line.startsWith('## ')) {
        html.push(`<h2>${formatInlineMarkdown(line.slice(3))}</h2>`);
        continue;
      }
      if (line.startsWith('# ')) {
        html.push(`<h1>${formatInlineMarkdown(line.slice(2))}</h1>`);
        continue;
      }
      if (line.startsWith('> ')) {
        html.push(`<blockquote>${formatInlineMarkdown(line.slice(2))}</blockquote>`);
        continue;
      }

      html.push(`<p>${formatInlineMarkdown(line)}</p>`);
    }

    if (inCode) {
      html.push('<pre><code>' + escapeHtml(codeBuffer.join('\n')) + '</code></pre>');
    }
    closeLists();

    return html.join('\n');
  }

  function switchDrawerTab(mode) {
    const tabWrite = document.getElementById('drawer-tab-write');
    const tabPreview = document.getElementById('drawer-tab-preview');
    const editorWrap = document.getElementById('drawer-editor-wrap');
    const previewWrap = document.getElementById('drawer-preview-wrap');
    const mdTools = document.getElementById('drawer-md-tools');

    if (mode === 'preview') {
      tabWrite?.classList.remove('active');
      tabPreview?.classList.add('active');
      if (editorWrap) editorWrap.style.display = 'none';
      if (mdTools) mdTools.style.display = 'none';
      if (previewWrap) previewWrap.style.display = 'block';
      refreshDrawerPreview();
    } else {
      tabPreview?.classList.remove('active');
      tabWrite?.classList.add('active');
      if (editorWrap) editorWrap.style.display = 'block';
      if (mdTools) mdTools.style.display = 'flex';
      if (previewWrap) previewWrap.style.display = 'none';
    }
  }

  function refreshDrawerPreview() {
    const renderEl = document.getElementById('drawer-markdown-render');
    if (!renderEl) return;
    const detailsInput = document.getElementById('edit-task-details');
    const text = detailsInput ? detailsInput.value : '';
    renderEl.innerHTML = renderMarkdown(text);
  }

  function insertMarkdownSnippet(type) {
    const textarea = document.getElementById('edit-task-details');
    if (!textarea) return;

    const start = textarea.selectionStart || 0;
    const end = textarea.selectionEnd || 0;
    const val = textarea.value;
    const selected = val.substring(start, end);

    let prefix = '';
    let suffix = '';
    let defaultText = '';

    switch (type) {
      case 'todo':
        prefix = '- [ ] ';
        defaultText = selected || 'Task';
        break;
      case 'bold':
        prefix = '**';
        suffix = '**';
        defaultText = selected || 'bold text';
        break;
      case 'italic':
        prefix = '*';
        suffix = '*';
        defaultText = selected || 'italic text';
        break;
      case 'code':
        prefix = '`';
        suffix = '`';
        defaultText = selected || 'code';
        break;
      case 'bullet':
        prefix = '- ';
        defaultText = selected || 'List item';
        break;
    }

    const replacement = selected ? `${prefix}${selected}${suffix}` : `${prefix}${defaultText}${suffix}`;
    textarea.value = val.substring(0, start) + replacement + val.substring(end);

    const newCursor = start + prefix.length + (selected ? selected.length : defaultText.length) + suffix.length;
    textarea.focus();
    textarea.setSelectionRange(newCursor, newCursor);

    triggerDrawerDetailsAutoSave();
  }

  function updateDrawerIssueBadgeAndLink(issueNum, repoFullName) {
    const badge = document.getElementById('edit-task-issue-badge');
    const statePill = document.getElementById('drawer-issue-state-pill');
    const refreshBtn = document.getElementById('drawer-btn-refresh-issue');
    const extLink = document.getElementById('drawer-issue-ext-link');

    const activeTask = state.editingTaskId ? state.tasks.find((t) => t.id === state.editingTaskId) : null;
    const repo = repoFullName || (activeTask ? activeTask.repoFullName : null);
    const num = issueNum ? parseInt(issueNum, 10) : null;
    const isGitHubRepo = !!(repo && !repo.startsWith('local/'));

    if (num && !isNaN(num) && num > 0) {
      const meta = getGitHubIssueStatusMeta(activeTask || { statusRaw: 'pending' });
      if (badge) {
        badge.style.display = 'inline-flex';
        badge.className = `drawer-issue-pill ${meta.cls}`;
        badge.innerHTML = `${meta.iconSvg}<span id="drawer-issue-badge-text">#${num} &middot; ${meta.label}</span>`;
      }
      if (statePill) {
        statePill.style.display = 'inline-flex';
        statePill.className = `gh-issue-state-pill ${meta.cls}`;
        statePill.innerHTML = `${meta.iconSvg}<span>${meta.label}</span>`;
      }
      if (refreshBtn) {
        refreshBtn.style.display = isGitHubRepo ? 'inline-flex' : 'none';
      }
      const href = sanitizeGitHubUrl(activeTask ? activeTask.gitHubHTMLURL : '', repo, num);
      if (href && extLink) {
        extLink.href = href;
        extLink.style.display = 'inline-flex';
      } else if (extLink) {
        extLink.style.display = 'none';
      }
    } else {
      if (badge) badge.style.display = 'none';
      if (statePill) statePill.style.display = 'none';
      if (refreshBtn) refreshBtn.style.display = 'none';
      if (extLink) extLink.style.display = 'none';
    }
  }

  let drawerTitleTimeout = null;
  function triggerDrawerTitleAutoSave() {
    if (!state.editingTaskId) return;
    clearTimeout(drawerTitleTimeout);
    drawerTitleTimeout = setTimeout(() => {
      saveDrawerTitle();
    }, 280);
  }

  function saveDrawerTitle() {
    if (!state.editingTaskId) return;
    const titleEl = document.getElementById('edit-task-title');
    if (!titleEl) return;
    const newTitle = titleEl.value.trim();
    if (!newTitle) return;
    updateTask(state.editingTaskId, { title: newTitle }, false);
  }

  let drawerDetailsTimeout = null;
  function triggerDrawerDetailsAutoSave() {
    if (!state.editingTaskId) return;
    clearTimeout(drawerDetailsTimeout);
    drawerDetailsTimeout = setTimeout(() => {
      saveDrawerDetails();
    }, 280);
  }

  function saveDrawerDetails() {
    if (!state.editingTaskId) return;
    const detailsEl = document.getElementById('edit-task-details');
    if (!detailsEl) return;
    updateTask(state.editingTaskId, { taskDetails: detailsEl.value }, false);
  }

  function openEditModal(taskId) {
    const task = state.tasks.find((t) => t.id === taskId);
    if (!task) return;

    state.editingTaskId = taskId;
    const modal = document.getElementById('edit-task-modal');
    if (!modal) return;

    // Breadcrumb project pill in drawer header
    const projBadgeText = document.getElementById('drawer-project-badge-text');
    if (projBadgeText) {
      projBadgeText.textContent = task.repoFullName || 'ProgList';
    }

    // Title input with auto-resize
    const titleInput = document.getElementById('edit-task-title');
    if (titleInput) {
      titleInput.value = task.title || '';
      autoResizeDrawerTitle();
    }

    // Description / Notes
    const detailsInput = document.getElementById('edit-task-details');
    if (detailsInput) {
      detailsInput.value = task.taskDetails || '';
    }

    // Reset to Write tab
    switchDrawerTab('write');

    // Pickers
    setPickerValue('edit-task-status', task.statusRaw || 'pending');
    setPickerValue('edit-task-priority', (task.priorityRaw || 'medium').toLowerCase());
    setPickerValue('edit-task-category', (task.categoryRaw || 'feature').toLowerCase());

    // Project Dropdown
    populateProjectDropdown('edit-task-project', task.repoFullName);

    // Cycle Dropdown
    populateCycleDropdown('edit-task-cycle', task.cycleId || '');

    // Due Date & Clear button
    const dueDateInput = document.getElementById('edit-task-due-date');
    const clearDateBtn = document.getElementById('drawer-btn-clear-date');
    const rawDate = task.dueDate ? String(task.dueDate).slice(0, 10) : '';
    if (dueDateInput) {
      dueDateInput.value = rawDate;
    }
    if (clearDateBtn) {
      clearDateBtn.style.display = rawDate ? 'inline-flex' : 'none';
    }

    // Issue Number & External Link
    const issueInput = document.getElementById('edit-task-issue-number');
    if (issueInput) {
      issueInput.value = task.gitHubIssueNumber ? String(task.gitHubIssueNumber) : '';
    }
    updateDrawerIssueBadgeAndLink(task.gitHubIssueNumber, task.repoFullName);

    // Linear Issue Identifier Pill (Desktop & Mobile)
    const idEl = document.getElementById('drawer-identifier-code');
    const mobileIdEl = document.getElementById('drawer-mobile-code');
    const displayId = task.identifier || (task.gitHubIssueNumber ? `ISSUE-${task.gitHubIssueNumber}` : 'TASK');
    if (idEl) {
      idEl.textContent = displayId;
    }
    if (mobileIdEl) {
      mobileIdEl.textContent = displayId;
    }

    const mobileMenu = document.getElementById('drawer-mobile-menu-dropdown');
    if (mobileMenu) {
      mobileMenu.style.display = 'none';
    }

    // Git Branch Preview
    const branchEl = document.getElementById('drawer-branch-preview');
    if (branchEl) {
      branchEl.textContent = getTaskBranchName(task);
      branchEl.title = `git checkout -b ${getTaskBranchName(task)}`;
    }

    // Auto-Close Metadata Row
    const autoCloseRow = document.getElementById('drawer-meta-autoclose-row');
    const autoCloseVal = document.getElementById('drawer-meta-autoclose-val');
    if (autoCloseRow && autoCloseVal) {
      if (task.autoClosedEvidence) {
        autoCloseRow.style.display = 'flex';
        autoCloseVal.textContent = `Closed via ${task.autoClosedEvidence.type} (${task.autoClosedEvidence.ref})`;
      } else {
        autoCloseRow.style.display = 'none';
      }
    }

    // Triage Queue status toggle
    const triageBtn = document.getElementById('drawer-btn-toggle-triage');
    const triageBtnText = document.getElementById('drawer-triage-btn-text');
    if (triageBtn && triageBtnText) {
      if (task.isTriage) {
        triageBtnText.textContent = 'In Triage (Remove)';
        triageBtn.classList.add('active');
      } else {
        triageBtnText.textContent = 'Move to Triage';
        triageBtn.classList.remove('active');
      }
    }

    // GitHub Labels, Author & Comments Metadata
    const labelsRow = document.getElementById('drawer-meta-labels-row');
    const labelsVal = document.getElementById('drawer-meta-labels-val');
    if (labelsRow && labelsVal) {
      const labelsHtml = renderGitHubLabelsHtml(task, 0);
      if (labelsHtml) {
        labelsRow.style.display = 'flex';
        labelsVal.innerHTML = labelsHtml;
      } else {
        labelsRow.style.display = 'none';
      }
    }

    const authorRow = document.getElementById('drawer-meta-author-row');
    const authorVal = document.getElementById('drawer-meta-author-val');
    if (authorRow && authorVal) {
      if (task.gitHubAuthor) {
        authorRow.style.display = 'flex';
        const avatarImg = (typeof task.gitHubAuthorAvatarURL === 'string' && /^https:\/\//i.test(task.gitHubAuthorAvatarURL))
          ? `<img src="${escapeHtml(task.gitHubAuthorAvatarURL)}" alt="">`
          : '';
        authorVal.innerHTML = `<span class="drawer-author-chip">${avatarImg}<span>@${escapeHtml(task.gitHubAuthor)}</span></span>`;
      } else {
        authorRow.style.display = 'none';
      }
    }

    const commentsRow = document.getElementById('drawer-meta-comments-row');
    const commentsVal = document.getElementById('drawer-meta-comments-val');
    if (commentsRow && commentsVal) {
      if (isTaskLinkedToGitHubIssue(task) && typeof task.gitHubCommentsCount === 'number') {
        commentsRow.style.display = 'flex';
        commentsVal.textContent = `${task.gitHubCommentsCount}`;
      } else {
        commentsRow.style.display = 'none';
      }
    }

    // Timestamps
    const createdEl = document.getElementById('drawer-meta-created');
    if (createdEl) {
      createdEl.textContent = formatRelativeTime(task.createdAt);
    }
    const updatedEl = document.getElementById('drawer-meta-updated');
    if (updatedEl) {
      updatedEl.textContent = formatRelativeTime(task.updatedAt);
    }

    // Open Slide-Over Drawer
    modal.classList.add('visible');
    modal.classList.add('open');

    setTimeout(() => {
      titleInput?.focus();
      autoResizeDrawerTitle();
    }, 60);
  }

  function openSettingsModal() {
    const modal = document.getElementById('settings-modal');
    if (!modal) return;

    const isDemo = !isAuthenticated();
    const demoBanner = document.getElementById('demo-sandbox-sync-banner');
    const advancedDetails = document.getElementById('advanced-sync-details');
    const urlInput = document.getElementById('settings-firebase-url');
    const emailInput = document.getElementById('settings-user-email');
    const tokenInput = document.getElementById('settings-firebase-token');

    if (demoBanner) demoBanner.style.display = isDemo ? 'block' : 'none';
    if (advancedDetails) advancedDetails.open = false;

    if (urlInput) {
      urlInput.value = state.settings.firebaseUrl || DEFAULT_FIREBASE_URL;
      urlInput.readOnly = isDemo;
    }
    if (emailInput) {
      emailInput.value = isDemo ? 'demo@proglist.app' : (state.settings.userEmail || DEFAULT_USER_EMAIL);
      emailInput.readOnly = isDemo;
    }
    if (tokenInput) {
      tokenInput.value = isDemo ? '' : (state.settings.firebaseAuthToken || '');
      tokenInput.readOnly = isDemo;
    }
    document.getElementById('settings-auto-sync').checked = state.settings.autoSync !== false;

    const timeStr = state.settings.lastSyncTimestamp
      ? new Date(state.settings.lastSyncTimestamp).toLocaleString('en-US', { dateStyle: 'short', timeStyle: 'short' })
      : '2 minutes ago';
    document.getElementById('settings-last-sync').textContent = timeStr;

    modal.hidden = false;
    modal.setAttribute('aria-hidden', 'false');
    modal.classList.add('visible');
  }

  // --- GitHub Repository Access Management Modal ---
  let currentModalAccountFilter = 'all';

  function isRepoOwnedByUser(repo, username) {
    if (!username || username === 'all') return true;
    const target = username.trim().toLowerCase();
    const repoOwner = (repo.owner || '').trim().toLowerCase();
    if (repoOwner && repoOwner === target) return true;
    const fullName = (repo.fullName || '').trim().toLowerCase();
    if (fullName.startsWith(target + '/')) return true;
    return false;
  }

  function openRepoAccessModal(preferredUsername = null) {
    const modal = document.getElementById('repo-access-modal');
    if (!modal) return;

    // Set or preserve account filter
    if (preferredUsername) {
      currentModalAccountFilter = preferredUsername;
    } else {
      currentModalAccountFilter = 'all';
    }

    // Reset search filter
    const searchInput = document.getElementById('repo-access-search-input');
    if (searchInput) searchInput.value = '';

    // Render account tabs, available list, and stats
    renderRepoAccessAccountTabs();
    renderRepoAccessList('');
    updateRepoAccessModalStats();

    modal.classList.add('visible');

    // Auto-fetch from GitHub in background
    if (currentModalAccountFilter !== 'all') {
      fetchGitHubReposForUser(currentModalAccountFilter, false);
    } else {
      const ghAccounts = state.gitHubAccounts || [];
      ghAccounts.forEach((acc) => {
        if (acc && acc.username) {
          fetchGitHubReposForUser(acc.username, false);
        }
      });
    }
  }

  function renderRepoAccessAccountTabs() {
    const tabsContainer = document.getElementById('repo-access-account-tabs');
    if (!tabsContainer) return;

    const accounts = state.gitHubAccounts || [];
    if (accounts.length === 0) {
      tabsContainer.style.display = 'none';
      return;
    }
    tabsContainer.style.display = 'flex';

    const allRepos = getAllAvailableRepos();
    const totalCount = allRepos.length;
    const totalLinked = allRepos.filter(r => r.isLinked).length;

    let tabsHtml = `
      <button type="button" class="repo-access-tab ${currentModalAccountFilter === 'all' ? 'active' : ''}" data-account-filter="all">
        <span>All Accounts</span>
        <span class="account-repo-stat-text" style="font-size: 11px; opacity: 0.85;">(${totalLinked}/${totalCount})</span>
      </button>
    `;

    accounts.forEach(acc => {
      const accRepos = allRepos.filter(r => isRepoOwnedByUser(r, acc.username));
      const accLinked = accRepos.filter(r => r.isLinked).length;
      const isActiveFilter = currentModalAccountFilter.toLowerCase() === acc.username.toLowerCase();
      tabsHtml += `
        <button type="button" class="repo-access-tab ${isActiveFilter ? 'active' : ''}" data-account-filter="${escapeHtml(acc.username)}">
          ${acc.avatarUrl ? `<img src="${escapeHtml(acc.avatarUrl)}" class="repo-access-tab-avatar" alt="">` : `
            <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor"><path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0024 12c0-6.63-5.37-12-12-12z"/></svg>
          `}
          <span>@${escapeHtml(acc.username)}</span>
          <span class="account-repo-stat-text" style="font-size: 11px; opacity: 0.85;">(${accLinked}/${accRepos.length})</span>
        </button>
      `;
    });

    tabsContainer.innerHTML = tabsHtml;

    tabsContainer.querySelectorAll('.repo-access-tab').forEach(btn => {
      btn.addEventListener('click', () => {
        const filterVal = btn.getAttribute('data-account-filter');
        currentModalAccountFilter = filterVal;
        renderRepoAccessAccountTabs();
        const searchInput = document.getElementById('repo-access-search-input');
        renderRepoAccessList(searchInput ? searchInput.value : '');
        updateRepoAccessModalStats();

        if (filterVal && filterVal !== 'all') {
          fetchGitHubReposForUser(filterVal, false);
        }
      });
    });
  }

  function getAllAvailableRepos() {
    if (!hasConnectedGitHubAccount()) return [];
    const map = new Map();

    // 1. First add all projects from state.projects that are GitHub repos
    state.projects.filter(p => !p.isLocal).forEach(p => {
      const key = (p.fullName || `${p.owner}/${p.name}`).toLowerCase();
      map.set(key, {
        name: p.name,
        fullName: p.fullName || `${p.owner}/${p.name}`,
        owner: p.owner || (p.fullName ? p.fullName.split('/')[0] : 'GitHub'),
        description: p.repoDescription || '',
        openIssuesCount: p.openIssuesCount || 0,
        starsCount: p.starsCount || 0,
        isPrivate: !!p.isPrivate,
        isLinked: !!p.isLinked,
        pushedAt: p.pushedAt || null,
        repoUpdatedAt: p.repoUpdatedAt || null
      });
    });

    // 2. Add or enrich discovered repos (preserve latest GitHub activity timestamps)
    (state.gitHubDiscoveredRepos || []).forEach(r => {
      const key = r.fullName.toLowerCase();
      const existingEntry = map.get(key);
      if (!existingEntry) {
        map.set(key, {
          name: r.name,
          fullName: r.fullName,
          owner: r.owner || (r.fullName ? r.fullName.split('/')[0] : 'GitHub'),
          description: r.description || '',
          openIssuesCount: r.openIssuesCount || 0,
          starsCount: r.starsCount || 0,
          isPrivate: !!r.isPrivate,
          isLinked: false,
          pushedAt: r.pushedAt || null,
          repoUpdatedAt: r.repoUpdatedAt || null
        });
      } else {
        if (!existingEntry.pushedAt && r.pushedAt) existingEntry.pushedAt = r.pushedAt;
        if (!existingEntry.repoUpdatedAt && r.repoUpdatedAt) existingEntry.repoUpdatedAt = r.repoUpdatedAt;
        if (r.isPrivate) existingEntry.isPrivate = true;
        if (!existingEntry.description && r.description) existingEntry.description = r.description;
      }
    });

    const getActivityTimestamp = (repo) => {
      const raw = repo.pushedAt || repo.repoUpdatedAt || '';
      if (!raw) return 0;
      const ts = Date.parse(raw);
      return Number.isNaN(ts) ? 0 : ts;
    };

    // Always sort most recently changed -> oldest; toggling isLinked never reorders rows
    return Array.from(map.values()).sort((a, b) => {
      const tsA = getActivityTimestamp(a);
      const tsB = getActivityTimestamp(b);
      if (tsA !== tsB) return tsB - tsA;
      return (a.fullName || '').localeCompare(b.fullName || '');
    });
  }

  function renderRepoAccessList(searchQuery = '') {
    const container = document.getElementById('repo-access-items-container');
    if (!container) return;

    const allRepos = getAllAvailableRepos();
    const q = (searchQuery || '').trim().toLowerCase();
    const filtered = allRepos.filter(r => {
      if (currentModalAccountFilter !== 'all' && !isRepoOwnedByUser(r, currentModalAccountFilter)) {
        return false;
      }
      if (!q) return true;
      return r.name.toLowerCase().includes(q) || r.fullName.toLowerCase().includes(q) || (r.description && r.description.toLowerCase().includes(q));
    });

    if (filtered.length === 0) {
      container.innerHTML = `
        <div style="text-align: center; padding: 32px 16px; color: var(--text-muted);">
          <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="margin-bottom: 8px; opacity: 0.7;"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>
          <div style="font-size: 13.5px; font-weight: 500;">No repositories found</div>
          <div style="font-size: 12px; margin-top: 4px;">Try another search or manually add a repository using "+ Add".</div>
        </div>
      `;
      return;
    }

    container.innerHTML = filtered.map(repo => {
      return `
        <div class="repo-access-item ${repo.isLinked ? 'is-linked' : ''}" data-repo-fullname="${escapeHtml(repo.fullName)}">
          <div class="repo-access-left">
            <div class="repo-access-icon ${repo.isPrivate ? 'private' : ''}">
              ${repo.isPrivate ? `
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"></rect><path d="M7 11V7a5 5 0 0 1 10 0v4"></path></svg>
              ` : `
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>
              `}
            </div>
            <div class="repo-access-details">
              <div class="repo-access-name-row">
                <span class="repo-access-name">${escapeHtml(repo.fullName)}</span>
                ${currentModalAccountFilter === 'all' && repo.owner ? `<span class="repo-access-owner-badge">@${escapeHtml(repo.owner)}</span>` : ''}
                ${repo.isLinked ? `<span class="account-status-capsule blue" style="font-size: 10.5px; padding: 2px 7px;">Access active</span>` : ''}
              </div>
              ${repo.description ? `<div class="repo-access-desc">${escapeHtml(repo.description)}</div>` : ''}
              <div class="repo-access-meta">
                ${(repo.pushedAt || repo.repoUpdatedAt) ? `<span>Updated ${escapeHtml(formatRelativeTime(repo.pushedAt || repo.repoUpdatedAt))}</span>` : ''}
                ${repo.openIssuesCount > 0 ? `<span>#${repo.openIssuesCount} issues</span>` : ''}
                ${repo.starsCount > 0 ? `<span>★ ${repo.starsCount}</span>` : ''}
                <span>${repo.isPrivate ? 'Private' : 'Public'}</span>
              </div>
            </div>
          </div>
          <div class="repo-access-toggle-wrap">
            <label class="apple-toggle" title="Toggle ProgList access">
              <input type="checkbox" class="repo-access-checkbox" data-repo="${escapeHtml(repo.fullName)}" ${repo.isLinked ? 'checked' : ''}>
              <span class="apple-toggle-slider"></span>
            </label>
          </div>
        </div>
      `;
    }).join('');

    // Attach checkbox toggle events
    container.querySelectorAll('.repo-access-checkbox').forEach(cb => {
      cb.addEventListener('change', () => {
        const repoFullName = cb.getAttribute('data-repo');
        const isChecked = cb.checked;
        toggleRepoAccess(repoFullName, isChecked);
      });
    });
  }

  function toggleRepoAccess(repoFullName, shouldHaveAccess) {
    const normKey = repoFullName.toLowerCase();
    let existing = state.projects.find(p => !p.isLocal && (p.fullName || '').toLowerCase() === normKey);

    if (existing) {
      existing.isLinked = shouldHaveAccess;
      existing.updatedAt = new Date().toISOString();
    } else if (shouldHaveAccess) {
      const parts = repoFullName.split('/');
      const owner = parts[0] || 'GitHub';
      const name = parts[1] || repoFullName;
      const meta = (state.gitHubDiscoveredRepos || []).find(r => r.fullName.toLowerCase() === normKey);
      const newProj = {
        id: safeUUID(),
        name: name,
        fullName: repoFullName,
        repoDescription: meta ? meta.description : 'GitHub repository',
        owner: owner,
        isLocal: false,
        isLinked: true,
        isPrivate: meta ? !!meta.isPrivate : false,
        starsCount: meta ? (meta.starsCount || 0) : 0,
        folderId: GITHUB_FOLDER_ID,
        openIssuesCount: meta ? (meta.openIssuesCount || 0) : 0,
        closedIssuesCount: meta ? (meta.closedIssuesCount || 0) : 0,
        pushedAt: meta ? (meta.pushedAt || null) : null,
        repoUpdatedAt: meta ? (meta.repoUpdatedAt || null) : null,
        repoCreatedAt: meta ? (meta.repoCreatedAt || null) : null,
        isArchived: meta ? !!meta.isArchived : false,
        createdAt: (meta && meta.repoCreatedAt) ? meta.repoCreatedAt : new Date().toISOString(),
        updatedAt: new Date().toISOString()
      };
      state.projects.push(newProj);
      syncGitHubMilestonesAndReleases(repoFullName, true).catch(() => {});
    }

    saveLocalState();
    renderSidebar();

    // Re-render repo list and tabs within modal to reflect state changes without losing scroll/search
    const listContainer = document.getElementById('repo-access-items-container');
    const prevScrollTop = listContainer ? listContainer.scrollTop : 0;
    renderRepoAccessAccountTabs();
    const searchInput = document.getElementById('repo-access-search-input');
    renderRepoAccessList(searchInput ? searchInput.value : '');
    if (listContainer) listContainer.scrollTop = prevScrollTop;
    updateRepoAccessModalStats();

    // Re-render detail pane if applicable
    if (state.sidebarSelection && state.sidebarSelection.type === 'folder' && state.sidebarSelection.folderId === GITHUB_FOLDER_ID) {
      renderDetailPane();
    } else if (state.sidebarSelection && state.sidebarSelection.type === 'account') {
      renderDetailPane();
    }

    syncWithCloud();
    if (shouldHaveAccess) {
      showToast(`Access enabled for ${repoFullName}. Syncing issues...`);
      syncGitHubIssuesForRepo(repoFullName, { showToast: true, force: true });
    } else {
      showToast(`Access removed for ${repoFullName}`);
    }
  }

  function updateRepoAccessModalStats() {
    const textEl = document.getElementById('repo-access-stats-text');
    if (!textEl) return;
    const all = getAllAvailableRepos();
    const scoped = (currentModalAccountFilter === 'all')
      ? all
      : all.filter(r => isRepoOwnedByUser(r, currentModalAccountFilter));
    const linked = scoped.filter(r => r.isLinked).length;
    if (currentModalAccountFilter === 'all') {
      textEl.textContent = `${linked} of ${scoped.length} repositories active (All Accounts)`;
    } else {
      textEl.textContent = `${linked} of ${scoped.length} repositories active for @${currentModalAccountFilter}`;
    }
  }

  async function fetchGitHubReposForUser(username, forceRefresh = false) {
    if (!username) return;
    const icon = document.getElementById('icon-refresh-gh-repos');
    if (icon) icon.classList.add('spinning');

    try {
      const account = (state.gitHubAccounts || []).find(
        (a) => (a.username || '').toLowerCase() === username.toLowerCase()
      );
      const headers = { 'Accept': 'application/vnd.github+json' };
      let apiUrl = `https://api.github.com/users/${encodeURIComponent(username)}/repos?sort=pushed&direction=desc&per_page=100`;
      if (account && account.token) {
        headers['Authorization'] = `Bearer ${account.token}`;
        apiUrl = 'https://api.github.com/user/repos?sort=pushed&direction=desc&per_page=100&affiliation=owner,collaborator,organization_member';
      }

      const res = await fetch(apiUrl, { headers });
      if (res.ok) {
        const data = await res.json();
        if (Array.isArray(data)) {
          if (!state.gitHubDiscoveredRepos) state.gitHubDiscoveredRepos = [];
          data.forEach(item => {
            const key = item.full_name.toLowerCase();
            const pushedAt = item.pushed_at || item.updated_at || null;
            const repoUpdatedAt = item.updated_at || item.pushed_at || null;
            const repoCreatedAt = item.created_at || null;
            const isArchived = !!item.archived;
            const starsCount = item.stargazers_count || 0;
            const openIssuesCount = item.open_issues_count || 0;
            const language = item.language || '';
            const existing = state.gitHubDiscoveredRepos.find(r => r.fullName.toLowerCase() === key);
            if (existing) {
              existing.description = item.description || existing.description;
              existing.starsCount = starsCount;
              existing.openIssuesCount = openIssuesCount;
              existing.isPrivate = !!item.private;
              existing.isArchived = isArchived;
              if (pushedAt) existing.pushedAt = pushedAt;
              if (repoUpdatedAt) existing.repoUpdatedAt = repoUpdatedAt;
              if (repoCreatedAt) {
                existing.repoCreatedAt = repoCreatedAt;
                existing.createdAt = repoCreatedAt;
              }
              if (language) existing.language = language;
            } else {
              state.gitHubDiscoveredRepos.push({
                name: item.name,
                fullName: item.full_name,
                owner: item.owner ? item.owner.login : username,
                description: item.description || 'GitHub repository',
                starsCount: starsCount,
                openIssuesCount: openIssuesCount,
                isPrivate: !!item.private,
                isArchived: isArchived,
                pushedAt,
                repoUpdatedAt,
                repoCreatedAt,
                createdAt: repoCreatedAt,
                language
              });
            }

            const existingProj = (state.projects || []).find(
              p => !p.isLocal && (p.fullName || '').toLowerCase() === key
            );
            if (existingProj) {
              if (pushedAt) existingProj.pushedAt = pushedAt;
              if (repoUpdatedAt) existingProj.repoUpdatedAt = repoUpdatedAt;
              if (repoCreatedAt) {
                existingProj.repoCreatedAt = repoCreatedAt;
                existingProj.createdAt = repoCreatedAt;
              }
              existingProj.isPrivate = !!item.private;
              existingProj.isArchived = isArchived;
              existingProj.starsCount = starsCount;
              existingProj.openIssuesCount = openIssuesCount;
              if (language) existingProj.language = language;
            }
          });
          saveLocalState();
          renderRepoAccessAccountTabs();
          const searchInput = document.getElementById('repo-access-search-input');
          renderRepoAccessList(searchInput ? searchInput.value : '');
          updateRepoAccessModalStats();
          if (forceRefresh) {
            showToast(`Found ${data.length} repositories for user @${username}`);
          }
        }
      }
    } catch (err) {
      console.warn('GitHub API fetch failed (offline or rate limited), using cached repos:', err);
      if (forceRefresh) {
        showToast('Using cached repositories (offline)');
      }
    } finally {
      if (icon) icon.classList.remove('spinning');
    }
  }

  // --- Linear-Style Command Palette (⌘K / Ctrl+K) ---
  let commandPaletteCurrentItems = [];
  let commandPaletteSelectedIndex = 0;

  function toggleTheme() {
    const currentStored = localStorage.getItem(STORAGE_KEYS.THEME);
    let effective = currentStored;
    if (!effective || effective === 'system') {
      effective = window.matchMedia('(prefers-color-scheme: light)').matches ? 'light' : 'dark';
    }
    const nextTheme = effective === 'dark' ? 'light' : 'dark';
    if (typeof window.applyTheme === 'function') {
      window.applyTheme(nextTheme);
    } else {
      const root = document.documentElement;
      const body = document.body;
      if (nextTheme === 'light') {
        root.setAttribute('data-theme', 'light');
        body.classList.add('light-theme');
        body.classList.remove('dark-theme');
      } else {
        root.setAttribute('data-theme', 'dark');
        body.classList.add('dark-theme');
        body.classList.remove('light-theme');
      }
      localStorage.setItem(STORAGE_KEYS.THEME, nextTheme);
    }
    showToast(`Theme switched to ${nextTheme === 'dark' ? 'Dark' : 'Light'} mode`);
  }

  function openCommandPalette() {
    const modal = document.getElementById('command-palette-modal');
    const input = document.getElementById('command-palette-input');
    if (!modal) return;

    // Close any open popovers / pickers
    document.querySelectorAll('.apple-picker-wrapper.open').forEach((w) => w.classList.remove('open'));

    if (input) input.value = '';
    commandPaletteSelectedIndex = 0;
    renderCommandPaletteResults('');

    document.body.classList.add('cmd-palette-open');
    modal.classList.add('visible');
    setTimeout(() => {
      input?.focus();
    }, 40);
  }

  function closeCommandPalette() {
    const modal = document.getElementById('command-palette-modal');
    const input = document.getElementById('command-palette-input');
    if (!modal) return;
    input?.blur();
    modal.classList.remove('visible');
    document.body.classList.remove('cmd-palette-open');
    commandPaletteCurrentItems = [];
    commandPaletteSelectedIndex = 0;
  }

  function toggleCommandPalette() {
    const modal = document.getElementById('command-palette-modal');
    if (modal && modal.classList.contains('visible')) {
      closeCommandPalette();
    } else {
      openCommandPalette();
    }
  }

  function getCommandPaletteItems(query) {
    const q = (query || '').trim().toLowerCase();
    const tokens = q ? q.split(/\s+/).filter(Boolean) : [];

    const matchesQuery = (textToSearch) => {
      if (!tokens.length) return true;
      const lower = textToSearch.toLowerCase();
      return tokens.every((token) => lower.includes(token));
    };

    // 1. Actions
    const allActions = [
      {
        id: 'action-new-task',
        title: 'Create new task',
        subtitle: 'Open task creation sheet',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>`,
        shortcut: '⌘N',
        keywords: 'new task create add issue bug feature note item',
        onSelect: () => {
          closeCommandPalette();
          openNewTaskModal();
        }
      },
      {
        id: 'action-sync',
        title: 'Sync with Cloud',
        subtitle: 'Synchronize Firebase, Gist & Google Drive',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>`,
        shortcut: '⌘R',
        keywords: 'sync cloud refresh backup update fetch push database',
        onSelect: () => {
          closeCommandPalette();
          syncWithCloud();
        }
      },
      {
        id: 'action-toggle-theme',
        title: 'Toggle Theme',
        subtitle: 'Switch between Dark and Light mode',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><path d="M12 1v2M12 21v2M4.22 4.22l1.42 1.42M18.36 18.36l1.42 1.42M1 12h2M21 12h2M4.22 19.78l1.42-1.42M18.36 5.64l1.42-1.42"/></svg>`,
        shortcut: '',
        keywords: 'toggle theme dark light mode appearance color scheme',
        onSelect: () => {
          closeCommandPalette();
          toggleTheme();
        }
      },
      {
        id: 'action-triage',
        title: 'Go to Triage / Inbox',
        subtitle: 'Review and evaluate incoming requests and issues',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="22 12 16 12 14 15 10 15 8 12 2 12"></polyline><path d="M5.45 5.11L2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.45-6.89A2 2 0 0 0 16.76 4H7.24a2 2 0 0 0-1.79 1.11z"></path></svg>`,
        shortcut: 'G T',
        keywords: 'triage inbox queue incoming unprocessed accept decline evaluate linear requests',
        onSelect: () => {
          closeCommandPalette();
          selectView('triage');
        }
      },
      {
        id: 'action-roadmaps',
        title: 'Go to Roadmaps & Timeline',
        subtitle: 'Project Gantt timeline, completion progress & critical milestones',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="3" y1="5" x2="21" y2="5"></line><line x1="3" y1="12" x2="21" y2="12"></line><line x1="3" y1="19" x2="21" y2="19"></line><rect x="5" y="3.5" width="6" height="3" rx="1.5" fill="currentColor" fill-opacity="0.25"></rect><rect x="9" y="10.5" width="9" height="3" rx="1.5" fill="currentColor" fill-opacity="0.25"></rect><rect x="7" y="17.5" width="5" height="3" rx="1.5" fill="currentColor" fill-opacity="0.25"></rect></svg>`,
        shortcut: 'G R',
        keywords: 'roadmaps roadmap timeline gantt projects milestones dates quarter linear delivery',
        onSelect: () => {
          closeCommandPalette();
          selectView('roadmaps');
        }
      },
      {
        id: 'action-insights',
        title: 'Go to Insights & Analytics',
        subtitle: 'Linear velocity charts, cumulative flow and project completion metrics',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="20" x2="18" y2="10"></line><line x1="12" y1="20" x2="12" y2="4"></line><line x1="6" y1="20" x2="6" y2="14"></line></svg>`,
        shortcut: 'G I',
        keywords: 'insights analytics velocity cumulative flow charts metrics linear statistics trends',
        onSelect: () => {
          closeCommandPalette();
          selectView('insights');
        }
      },
      {
        id: 'action-all-tasks',
        title: 'Go to All Tasks',
        subtitle: 'View aggregate list of all tasks',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 11 12 14 22 4"></polyline><path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11"></path></svg>`,
        shortcut: '',
        keywords: 'all tasks overview aggregate view list go to navigation',
        onSelect: () => {
          closeCommandPalette();
          selectView('allTasks');
        }
      },
      {
        id: 'action-view-cycles',
        title: 'Go to Cycles (Sprints)',
        subtitle: 'Current, upcoming and previous 2-week cycles',
        category: 'Navigation',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10" stroke-dasharray="5 3"></circle><path d="M12 6v6l4 2"></path></svg>`,
        shortcut: '',
        keywords: 'cycles sprints linear burndown progress 2-week current upcoming previous rollover',
        onSelect: () => {
          closeCommandPalette();
          selectView('cycles');
        }
      },
      {
        id: 'action-new-cycle',
        title: 'Define New 2-Week Cycle',
        subtitle: 'Create the next sprint cadence',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>`,
        shortcut: '',
        keywords: 'new cycle create sprint schedule cadence 2-week',
        onSelect: () => {
          closeCommandPalette();
          openNewCycleModal();
        }
      },
      {
        id: 'action-filter-overdue',
        title: 'Filter Overdue Tasks',
        subtitle: 'Show only overdue tasks with SLA breaches',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 16 16" fill="none"><circle cx="8" cy="8" r="6" stroke="#f87171" stroke-width="1.6"/><path d="M8 5v3.5M8 11h.01" stroke="#f87171" stroke-width="1.8" stroke-linecap="round"/></svg>`,
        shortcut: '',
        keywords: 'overdue late deadline sla expired breach tasks filter',
        onSelect: () => {
          closeCommandPalette();
          state.filters.status = 'overdue';
          state.taskViewMode = 'list';
          renderMainSplitView();
          showToast('Filtering overdue tasks');
        }
      },
      {
        id: 'action-github-hub',
        title: 'Go to GitHub Hub & AI',
        subtitle: 'Repositories, issues and LLM prompt context export',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor"><path d="M12 0C5.37 0 0 5.37 0 12c0 5.31 3.435 9.795 8.205 11.385.6.105.825-.255.825-.57 0-.285-.015-1.23-.015-2.235-3.015.555-3.795-.735-4.035-1.41-.135-.345-.72-1.41-1.23-1.695-.42-.225-1.02-.78-.015-.795.945-.015 1.62.87 1.845 1.23 1.08 1.815 2.805 1.305 3.495.99.105-.78.42-1.305.765-1.605-2.67-.3-5.46-1.335-5.46-5.925 0-1.305.465-2.385 1.23-3.225-.12-.3-.54-1.53.12-3.18 0 0 1.005-.315 3.3 1.23.96-.27 1.98-.405 3-.405s2.04.135 3 .405c2.295-1.56 3.3-1.23 3.3-1.23.66 1.65.24 2.88.12 3.18.765.84 1.23 1.905 1.23 3.225 0 4.605-2.805 5.625-5.475 5.925.435.375.81 1.095.81 2.22 0 1.605-.015 2.895-.015 3.3 0 .315.225.69.825.57A12.02 12.02 0 0024 12c0-6.63-5.37-12-12-12z"/></svg>`,
        shortcut: '',
        keywords: 'github hub repositories ai context prompt export llm claude chatgpt',
        onSelect: () => {
          closeCommandPalette();
          selectView('githubHub');
        }
      },
      {
        id: 'action-settings',
        title: 'Open Settings & Profile',
        subtitle: 'User profile, credentials and sync settings',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"></circle><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"></path></svg>`,
        shortcut: '',
        keywords: 'settings account profile config preferences cloud user',
        onSelect: () => {
          closeCommandPalette();
          selectView('account');
        }
      },
      {
        id: 'action-manage-repos',
        title: 'Manage GitHub Repositories',
        subtitle: 'Select repositories accessible to ProgList',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>`,
        shortcut: '',
        keywords: 'github repos repositories access permissions sync repo selection',
        onSelect: () => {
          closeCommandPalette();
          openRepoAccessModal();
        }
      },
      {
        id: 'action-new-project',
        title: 'Create new project',
        subtitle: 'Add local or GitHub repository project',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>`,
        shortcut: '⇧⌘N',
        keywords: 'new project create add repository local repo',
        onSelect: () => {
          closeCommandPalette();
          openNewProjectModal();
        }
      },
      {
        id: 'action-new-folder',
        title: 'Create new folder',
        subtitle: 'Organize projects into custom folders',
        category: 'Actions',
        iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path><line x1="12" y1="11" x2="12" y2="17"></line><line x1="9" y1="14" x2="15" y2="14"></line></svg>`,
        shortcut: '',
        keywords: 'new folder create add organize group directory',
        onSelect: () => {
          closeCommandPalette();
          openNewFolderModal();
        }
      }
    ];

    const matchingActions = allActions.filter((a) =>
      matchesQuery(`${a.title} ${a.subtitle} ${a.keywords}`)
    );

    // 2. Projects & Folders
    const projectItems = [];
    getAccessibleProjects().forEach((proj) => {
      const searchStr = `${proj.name} ${proj.fullName || ''} ${proj.repoDescription || ''}`;
      if (matchesQuery(searchStr)) {
        projectItems.push({
          id: `project-${proj.id}`,
          title: proj.name,
          subtitle: proj.fullName || (proj.isLocal ? 'Local Project' : 'GitHub Repository'),
          category: 'Projects',
          badge: proj.isLocal ? 'Local' : 'GitHub',
          iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>`,
          onSelect: () => {
            closeCommandPalette();
            selectProject(proj.fullName || proj.name);
          }
        });
      }
    });

    state.folders.forEach((folder) => {
      const searchStr = `${folder.name} folder`;
      if (matchesQuery(searchStr)) {
        projectItems.push({
          id: `folder-${folder.id}`,
          title: `${folder.name} Folder`,
          subtitle: 'Navigate to folder',
          category: 'Projects',
          badge: 'Folder',
          iconSvg: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"></path></svg>`,
          onSelect: () => {
            closeCommandPalette();
            selectFolder(folder.id);
          }
        });
      }
    });

    // 3. Tasks
    const taskItems = [];
    state.tasks.forEach((task) => {
      if (!isTaskVisibleForActiveAccounts(task)) return;
      const searchStr = `${task.title || ''} ${task.identifier || ''} ${getTaskBranchName(task)} ${task.taskDetails || ''} ${task.repoFullName || ''} ${task.categoryRaw || ''} ${task.priorityRaw || ''} ${task.gitHubIssueNumber ? '#' + task.gitHubIssueNumber : ''}`;
      if (matchesQuery(searchStr)) {
        const statusMeta = STATUS_MAP[task.statusRaw] || STATUS_MAP.pending;
        taskItems.push({
          id: `task-${task.id}`,
          title: task.title,
          subtitle: `${task.identifier ? task.identifier + ' • ' : ''}${task.repoFullName || 'Local'}${task.gitHubIssueNumber ? ' • #' + task.gitHubIssueNumber : ''}`,
          category: 'Tasks',
          badge: statusMeta.label,
          badgeClass: statusMeta.pillClass,
          iconSvg: statusMeta.iconSvg,
          iconColor: statusMeta.color,
          onSelect: () => {
            closeCommandPalette();
            if (task.repoFullName) {
              selectProject(task.repoFullName);
            }
            openEditModal(task.id);
          }
        });
      }
    });

    // If query is empty, keep tasks bounded to top 15 most relevant
    const finalTasks = q ? taskItems : taskItems.slice(0, 15);

    return {
      Actions: matchingActions,
      Projects: projectItems,
      Tasks: finalTasks
    };
  }

  function renderCommandPaletteResults(query) {
    const resultsContainer = document.getElementById('command-palette-results');
    if (!resultsContainer) return;

    const categorized = getCommandPaletteItems(query);
    const q = (query || '').trim();
    commandPaletteCurrentItems = [];

    let html = '';
    const categories = ['Actions', 'Projects', 'Tasks'];

    categories.forEach((cat) => {
      const items = categorized[cat] || [];
      if (items.length > 0) {
        html += `<div class="cmd-palette-group">`;
        html += `<div class="cmd-palette-group-title">${cat}</div>`;
        items.forEach((item) => {
          const itemIndex = commandPaletteCurrentItems.length;
          commandPaletteCurrentItems.push(item);
          const isSelected = itemIndex === commandPaletteSelectedIndex;

          html += `
            <div class="cmd-palette-item ${isSelected ? 'selected' : ''}" data-palette-index="${itemIndex}" role="option" aria-selected="${isSelected ? 'true' : 'false'}">
              <div class="cmd-palette-item-left">
                <span class="cmd-palette-item-icon" style="${item.iconColor ? 'color: ' + item.iconColor + ';' : ''}">
                  ${item.iconSvg}
                </span>
                <div class="cmd-palette-item-text">
                  <div class="cmd-palette-item-title-row">
                    <span class="cmd-palette-item-title">${escapeHtml(item.title)}</span>
                  </div>
                  ${item.subtitle ? `<span class="cmd-palette-item-meta">${escapeHtml(item.subtitle)}</span>` : ''}
                </div>
              </div>
              <div class="cmd-palette-item-right">
                ${item.shortcut ? `<kbd class="cmd-palette-item-shortcut">${item.shortcut}</kbd>` : ''}
                ${item.badge ? `<span class="cmd-palette-badge ${item.badgeClass || ''}">${escapeHtml(item.badge)}</span>` : ''}
                <span class="cmd-palette-item-chevron-mobile" aria-hidden="true">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">
                    <polyline points="9 18 15 12 9 6"></polyline>
                  </svg>
                </span>
              </div>
            </div>
          `;
        });
        html += `</div>`;
      }
    });

    if (commandPaletteCurrentItems.length === 0) {
      html = `
        <div class="cmd-palette-empty">
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" style="opacity: 0.5;">
            <circle cx="11" cy="11" r="8"></circle>
            <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
          </svg>
          <div>No results found for "<strong>${escapeHtml(q)}</strong>"</div>
        </div>
      `;
    }

    resultsContainer.innerHTML = html;

    // Reset or clamp index
    if (commandPaletteSelectedIndex >= commandPaletteCurrentItems.length) {
      commandPaletteSelectedIndex = 0;
    }
    updateCommandPaletteSelection();

    // Attach click and mouseenter events to each rendered item
    resultsContainer.querySelectorAll('.cmd-palette-item').forEach((el) => {
      const idx = parseInt(el.getAttribute('data-palette-index'), 10);
      el.addEventListener('mouseenter', () => {
        commandPaletteSelectedIndex = idx;
        updateCommandPaletteSelection();
      });
      el.addEventListener('click', (e) => {
        e.preventDefault();
        e.stopPropagation();
        executeSelectedCommandPaletteItem();
      });
    });
  }

  function updateCommandPaletteSelection() {
    const items = document.querySelectorAll('.cmd-palette-item');
    items.forEach((item, idx) => {
      const isSel = idx === commandPaletteSelectedIndex;
      item.classList.toggle('selected', isSel);
      item.setAttribute('aria-selected', isSel ? 'true' : 'false');
      if (isSel) {
        item.scrollIntoView({ block: 'nearest' });
      }
    });
  }

  function navigateCommandPalette(direction) {
    if (!commandPaletteCurrentItems.length) return;
    commandPaletteSelectedIndex = (commandPaletteSelectedIndex + direction + commandPaletteCurrentItems.length) % commandPaletteCurrentItems.length;
    updateCommandPaletteSelection();
  }

  function executeSelectedCommandPaletteItem() {
    const item = commandPaletteCurrentItems[commandPaletteSelectedIndex];
    if (item && typeof item.onSelect === 'function') {
      item.onSelect();
    }
  }

  function closeModals() {
    document.querySelectorAll('.modal-overlay').forEach((m) => {
      m.classList.remove('visible');
      m.classList.remove('open');
      if (m.id === 'settings-modal') {
        m.hidden = true;
        m.setAttribute('aria-hidden', 'true');
      }
    });
    document.querySelectorAll('.apple-picker-wrapper.open').forEach((w) => w.classList.remove('open'));
    const mobileMenu = document.getElementById('drawer-mobile-menu-dropdown');
    if (mobileMenu) {
      mobileMenu.style.display = 'none';
      document.getElementById('drawer-mobile-btn-more')?.setAttribute('aria-expanded', 'false');
    }
    closeCommandPalette();
    closeLinearPopovers();
    state.editingTaskId = null;
  }

  function populateProjectDropdown(elementId, selectedValue = null) {
    const select = document.getElementById(elementId);
    if (!select) return;

    const projectSet = new Set();
    getAccessibleProjects().forEach((p) => projectSet.add(p.fullName || p.name));
    state.tasks.forEach((t) => {
      if (t.repoFullName && isGitHubRepoAccessible(t.repoFullName)) projectSet.add(t.repoFullName);
    });

    select.innerHTML = Array.from(projectSet)
      .map((name) => `<option value="${escapeHtml(name)}" ${name === selectedValue ? 'selected' : ''}>${escapeHtml(name)}</option>`)
      .join('');
  }

  function populateCyclePicker(inputId, selectedValue) {
    const hiddenInput = document.getElementById(inputId);
    if (!hiddenInput) return;
    const wrapper = hiddenInput.closest('.apple-picker-wrapper');
    if (!wrapper) return;
    const dropdown = wrapper.querySelector('.apple-picker-dropdown');
    if (!dropdown) return;

    const currentCycle = getCurrentCycle();
    const upcomingCycles = getUpcomingCycles();
    const activeVal = selectedValue !== undefined ? selectedValue : (currentCycle ? currentCycle.id : '');

    hiddenInput.value = activeVal;

    let optionsHtml = `
      <div class="apple-picker-option ${activeVal === '' ? 'selected' : ''}" data-value="" role="option">
        <span class="option-icon" style="color: var(--text-muted);"><svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"></circle><line x1="4.93" y1="4.93" x2="19.07" y2="19.07"></line></svg></span>
        <span class="option-label">No Cycle (Backlog)</span>
        <svg class="option-check" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
      </div>
    `;

    if (currentCycle) {
      const isSelected = activeVal === currentCycle.id;
      const dateRange = formatCycleDateRange(currentCycle.startDate, currentCycle.endDate);
      optionsHtml += `
        <div class="apple-picker-option ${isSelected ? 'selected' : ''}" data-value="${currentCycle.id}" role="option">
          <span class="option-icon" style="color: var(--apple-green);"><svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10" stroke-dasharray="5 3"></circle><path d="M12 6v6l4 2"></path></svg></span>
          <span class="option-label">${escapeHtml(currentCycle.name)}: ${dateRange} (Current)</span>
          <svg class="option-check" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
        </div>
      `;
    }

    upcomingCycles.forEach((c) => {
      const isSelected = activeVal === c.id;
      const dateRange = formatCycleDateRange(c.startDate, c.endDate);
      optionsHtml += `
        <div class="apple-picker-option ${isSelected ? 'selected' : ''}" data-value="${c.id}" role="option">
          <span class="option-icon" style="color: var(--linear-accent);"><svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10" stroke-dasharray="5 3"></circle><path d="M12 6v6l4 2"></path></svg></span>
          <span class="option-label">${escapeHtml(c.name)}: ${dateRange}</span>
          <svg class="option-check" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>
        </div>
      `;
    });

    dropdown.innerHTML = optionsHtml;

    // Update trigger label and icon
    const triggerIcon = wrapper.querySelector('.apple-picker-icon');
    const triggerLabel = wrapper.querySelector('.apple-picker-label');
    const selectedCycle = state.cycles.find((c) => c.id === activeVal);

    if (triggerLabel) {
      triggerLabel.textContent = selectedCycle ? selectedCycle.name : (activeVal === '' ? 'No Cycle' : 'Cycle');
    }
    if (triggerIcon) {
      if (selectedCycle) {
        const isCur = currentCycle && currentCycle.id === selectedCycle.id;
        triggerIcon.style.color = isCur ? 'var(--apple-green)' : 'var(--linear-accent)';
      } else {
        triggerIcon.style.color = 'var(--text-muted)';
      }
    }
  }

  function populateCycleDropdown(elementId, selectedValue = null) {
    const select = document.getElementById(elementId);
    if (!select) return;

    const currentCycle = getCurrentCycle();
    const upcomingCycles = getUpcomingCycles();
    const previousCycles = getPreviousCycles();

    let html = `<option value="">No Cycle (Backlog)</option>`;

    if (currentCycle) {
      const dateRange = formatCycleDateRange(currentCycle.startDate, currentCycle.endDate);
      html += `
        <optgroup label="Current Cycle">
          <option value="${currentCycle.id}" ${currentCycle.id === selectedValue ? 'selected' : ''}>
            ${escapeHtml(currentCycle.name)}: ${dateRange} (Current)
          </option>
        </optgroup>
      `;
    }

    if (upcomingCycles.length > 0) {
      html += `<optgroup label="Upcoming Cycles">`;
      upcomingCycles.forEach((c) => {
        const dateRange = formatCycleDateRange(c.startDate, c.endDate);
        html += `<option value="${c.id}" ${c.id === selectedValue ? 'selected' : ''}>${escapeHtml(c.name)}: ${dateRange}</option>`;
      });
      html += `</optgroup>`;
    }

    if (previousCycles.length > 0) {
      html += `<optgroup label="Previous Cycles">`;
      previousCycles.forEach((c) => {
        const dateRange = formatCycleDateRange(c.startDate, c.endDate);
        html += `<option value="${c.id}" ${c.id === selectedValue ? 'selected' : ''}>${escapeHtml(c.name)}: ${dateRange}</option>`;
      });
      html += `</optgroup>`;
    }

    select.innerHTML = html;
  }

  // --- Apple HIG System Dialog Engine (Confirm / Alert / Prompt) ---
  const DIALOG_ICONS = {
    danger: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"></path><line x1="12" y1="9" x2="12" y2="13"></line><line x1="12" y1="17" x2="12.01" y2="17"></line></svg>',
    warning: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"></circle><line x1="12" y1="8" x2="12" y2="12"></line><line x1="12" y1="16" x2="12.01" y2="16"></line></svg>',
    info: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"></circle><line x1="12" y1="16" x2="12" y2="12"></line><line x1="12" y1="8" x2="12.01" y2="8"></line></svg>',
    success: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="20 6 9 17 4 12"></polyline></svg>'
  };

  let activeDialogResolver = null;

  function showConfirm({
    title = 'Confirm Action',
    message = 'Are you sure you want to proceed?',
    confirmText = 'Confirm',
    cancelText = 'Cancel',
    isDestructive = false,
    icon = null
  } = {}) {
    return new Promise((resolve) => {
      const modal = document.getElementById('app-dialog-modal');
      const titleEl = document.getElementById('dialog-title');
      const msgEl = document.getElementById('dialog-message');
      const iconContainer = document.getElementById('dialog-icon-container');
      const bodyEl = document.getElementById('dialog-body');
      const inputEl = document.getElementById('dialog-input');
      const cancelBtn = document.getElementById('dialog-btn-cancel');
      const confirmBtn = document.getElementById('dialog-btn-confirm');

      if (!modal || !confirmBtn || !cancelBtn) {
        resolve(window.confirm(message));
        return;
      }

      if (activeDialogResolver) {
        activeDialogResolver(false);
        activeDialogResolver = null;
      }

      const iconType = icon || (isDestructive ? 'danger' : 'info');
      if (iconContainer) {
        iconContainer.className = `dialog-icon-wrapper icon-${iconType}`;
        iconContainer.innerHTML = DIALOG_ICONS[iconType] || DIALOG_ICONS.info;
      }

      if (titleEl) titleEl.textContent = title;
      if (msgEl) msgEl.textContent = message;

      if (bodyEl) bodyEl.style.display = 'none';
      if (inputEl) inputEl.value = '';

      cancelBtn.style.display = 'inline-flex';
      cancelBtn.textContent = cancelText;

      confirmBtn.textContent = confirmText;
      confirmBtn.className = isDestructive ? 'apple-btn apple-btn-danger' : 'apple-btn';

      const cleanup = (result) => {
        modal.classList.remove('visible');
        modal.setAttribute('aria-hidden', 'true');
        modal.setAttribute('hidden', '');
        setTimeout(() => {
          modal.style.display = 'none';
        }, 180);
        document.removeEventListener('keydown', handleKeyDown);
        cancelBtn.removeEventListener('click', handleCancel);
        confirmBtn.removeEventListener('click', handleConfirm);
        modal.removeEventListener('click', handleBackdrop);
        activeDialogResolver = null;
        resolve(result);
      };

      const handleCancel = () => cleanup(false);
      const handleConfirm = () => cleanup(true);

      const handleBackdrop = (e) => {
        if (e.target === modal) cleanup(false);
      };

      const handleKeyDown = (e) => {
        if (e.key === 'Escape') {
          e.preventDefault();
          cleanup(false);
        } else if (e.key === 'Enter') {
          e.preventDefault();
          cleanup(true);
        }
      };

      activeDialogResolver = cleanup;

      cancelBtn.addEventListener('click', handleCancel);
      confirmBtn.addEventListener('click', handleConfirm);
      modal.addEventListener('click', handleBackdrop);
      document.addEventListener('keydown', handleKeyDown);

      modal.removeAttribute('hidden');
      modal.setAttribute('aria-hidden', 'false');
      modal.style.display = 'flex';
      requestAnimationFrame(() => {
        modal.classList.add('visible');
        if (isDestructive) {
          cancelBtn.focus();
        } else {
          confirmBtn.focus();
        }
      });
    });
  }

  function showAlert({
    title = 'Notice',
    message = '',
    buttonText = 'OK',
    type = 'info'
  } = {}) {
    return new Promise((resolve) => {
      const modal = document.getElementById('app-dialog-modal');
      const titleEl = document.getElementById('dialog-title');
      const msgEl = document.getElementById('dialog-message');
      const iconContainer = document.getElementById('dialog-icon-container');
      const bodyEl = document.getElementById('dialog-body');
      const cancelBtn = document.getElementById('dialog-btn-cancel');
      const confirmBtn = document.getElementById('dialog-btn-confirm');

      if (!modal || !confirmBtn) {
        window.alert(message);
        resolve();
        return;
      }

      if (activeDialogResolver) {
        activeDialogResolver();
        activeDialogResolver = null;
      }

      const iconType = type in DIALOG_ICONS ? type : 'info';
      if (iconContainer) {
        iconContainer.className = `dialog-icon-wrapper icon-${iconType}`;
        iconContainer.innerHTML = DIALOG_ICONS[iconType] || DIALOG_ICONS.info;
      }

      if (titleEl) titleEl.textContent = title;
      if (msgEl) msgEl.textContent = message;

      if (bodyEl) bodyEl.style.display = 'none';
      if (cancelBtn) cancelBtn.style.display = 'none';

      confirmBtn.textContent = buttonText;
      confirmBtn.className = 'apple-btn';

      const cleanup = () => {
        modal.classList.remove('visible');
        modal.setAttribute('aria-hidden', 'true');
        modal.setAttribute('hidden', '');
        setTimeout(() => {
          modal.style.display = 'none';
          if (cancelBtn) cancelBtn.style.display = 'inline-flex';
        }, 180);
        document.removeEventListener('keydown', handleKeyDown);
        confirmBtn.removeEventListener('click', handleConfirm);
        modal.removeEventListener('click', handleBackdrop);
        activeDialogResolver = null;
        resolve();
      };

      const handleConfirm = () => cleanup();
      const handleBackdrop = (e) => {
        if (e.target === modal) cleanup();
      };
      const handleKeyDown = (e) => {
        if (e.key === 'Escape' || e.key === 'Enter') {
          e.preventDefault();
          cleanup();
        }
      };

      activeDialogResolver = cleanup;

      confirmBtn.addEventListener('click', handleConfirm);
      modal.addEventListener('click', handleBackdrop);
      document.addEventListener('keydown', handleKeyDown);

      modal.removeAttribute('hidden');
      modal.setAttribute('aria-hidden', 'false');
      modal.style.display = 'flex';
      requestAnimationFrame(() => {
        modal.classList.add('visible');
        confirmBtn.focus();
      });
    });
  }

  function showPrompt({
    title = 'Input Required',
    message = '',
    placeholder = '',
    defaultValue = '',
    confirmText = 'OK',
    cancelText = 'Cancel',
    isDestructive = false
  } = {}) {
    return new Promise((resolve) => {
      const modal = document.getElementById('app-dialog-modal');
      const titleEl = document.getElementById('dialog-title');
      const msgEl = document.getElementById('dialog-message');
      const iconContainer = document.getElementById('dialog-icon-container');
      const bodyEl = document.getElementById('dialog-body');
      const inputEl = document.getElementById('dialog-input');
      const cancelBtn = document.getElementById('dialog-btn-cancel');
      const confirmBtn = document.getElementById('dialog-btn-confirm');

      if (!modal || !confirmBtn || !inputEl) {
        resolve(window.prompt(message, defaultValue));
        return;
      }

      if (activeDialogResolver) {
        activeDialogResolver(null);
        activeDialogResolver = null;
      }

      if (iconContainer) {
        iconContainer.className = 'dialog-icon-wrapper icon-info';
        iconContainer.innerHTML = DIALOG_ICONS.info;
      }

      if (titleEl) titleEl.textContent = title;
      if (msgEl) msgEl.textContent = message;

      if (bodyEl) bodyEl.style.display = 'flex';
      inputEl.placeholder = placeholder || '';
      inputEl.value = defaultValue || '';

      if (cancelBtn) {
        cancelBtn.style.display = 'inline-flex';
        cancelBtn.textContent = cancelText;
      }

      confirmBtn.textContent = confirmText;
      confirmBtn.className = isDestructive ? 'apple-btn apple-btn-danger' : 'apple-btn';

      const cleanup = (result) => {
        modal.classList.remove('visible');
        modal.setAttribute('aria-hidden', 'true');
        modal.setAttribute('hidden', '');
        setTimeout(() => {
          modal.style.display = 'none';
          if (bodyEl) bodyEl.style.display = 'none';
        }, 180);
        document.removeEventListener('keydown', handleKeyDown);
        if (cancelBtn) cancelBtn.removeEventListener('click', handleCancel);
        confirmBtn.removeEventListener('click', handleConfirm);
        modal.removeEventListener('click', handleBackdrop);
        activeDialogResolver = null;
        resolve(result);
      };

      const handleCancel = () => cleanup(null);
      const handleConfirm = () => cleanup(inputEl.value);

      const handleBackdrop = (e) => {
        if (e.target === modal) cleanup(null);
      };

      const handleKeyDown = (e) => {
        if (e.key === 'Escape') {
          e.preventDefault();
          cleanup(null);
        } else if (e.key === 'Enter') {
          e.preventDefault();
          cleanup(inputEl.value);
        }
      };

      activeDialogResolver = cleanup;

      if (cancelBtn) cancelBtn.addEventListener('click', handleCancel);
      confirmBtn.addEventListener('click', handleConfirm);
      modal.addEventListener('click', handleBackdrop);
      document.addEventListener('keydown', handleKeyDown);

      modal.removeAttribute('hidden');
      modal.setAttribute('aria-hidden', 'false');
      modal.style.display = 'flex';
      requestAnimationFrame(() => {
        modal.classList.add('visible');
        inputEl.focus();
        inputEl.select();
      });
    });
  }

  window.showConfirm = showConfirm;
  window.showAlert = showAlert;
  window.showPrompt = showPrompt;

  // --- Toast Notification Engine ---
  let toastTimer = null;
  const TOAST_ICONS = {
    success: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><polyline points="20 6 9 17 4 12"></polyline></svg>',
    error: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><circle cx="12" cy="12" r="10"></circle><line x1="15" y1="9" x2="9" y2="15"></line><line x1="9" y1="9" x2="15" y2="15"></line></svg>',
    warning: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"></path><line x1="12" y1="9" x2="12" y2="13"></line><line x1="12" y1="17" x2="12.01" y2="17"></line></svg>',
    info: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5"><circle cx="12" cy="12" r="10"></circle><line x1="12" y1="16" x2="12" y2="12"></line><line x1="12" y1="8" x2="12.01" y2="8"></line></svg>'
  };

  function showToast(message, type = null, duration = 2800) {
    const toast = document.getElementById('app-toast');
    if (!toast) return;

    const iconEl = document.getElementById('toast-icon-badge');
    const textEl = document.getElementById('toast-message-text');

    if (!type) {
      const lower = String(message).toLowerCase();
      if (lower.includes('error') || lower.includes('failed') || lower.includes('blocked') || lower.includes('cancelled') || lower.includes('deleted')) {
        type = 'error';
      } else if (lower.includes('success') || lower.includes('saved') || lower.includes('created') || lower.includes('copied') || lower.includes('synced') || lower.includes('accepted') || lower.includes('✓') || lower.includes('🎉')) {
        type = 'success';
      } else if (lower.includes('warning') || lower.includes('please') || lower.includes('no active') || lower.includes('alert')) {
        type = 'warning';
      } else {
        type = 'info';
      }
    }

    toast.classList.remove('toast-success', 'toast-error', 'toast-warning', 'toast-info');
    toast.classList.add(`toast-${type}`);

    if (iconEl && textEl) {
      iconEl.innerHTML = TOAST_ICONS[type] || TOAST_ICONS.info;
      textEl.textContent = message;
    } else {
      toast.textContent = message;
    }

    toast.classList.add('visible');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
      toast.classList.remove('visible');
    }, duration);
  }

  window.showToast = showToast;

  // --- Top-Level View Switcher (App vs Sign In vs Showcase) ---
  function switchView(viewName) {
    if (!viewName) viewName = 'app';

    state.activeView = viewName;
    saveLocalState();

    const appSection = document.getElementById('pwa-app-section');
    const signinSection = document.getElementById('signin-section');
    const showcaseSection = document.getElementById('showcase-section');
    const tabAppBtn = document.getElementById('view-app-btn');
    const tabSigninBtn = document.getElementById('view-signin-btn');
    const tabShowcaseBtn = document.getElementById('view-showcase-btn');

    const appWindow = document.getElementById('app-window');
    const macToolbar = document.querySelector('.mac-toolbar');
    const macFooter = document.querySelector('.mac-footer');
    const windowContent = document.querySelector('.window-content');

    tabAppBtn?.classList.remove('active');
    tabSigninBtn?.classList.remove('active');
    tabShowcaseBtn?.classList.remove('active');

    if (viewName === 'signin') {
      if (appSection) {
        appSection.style.setProperty('display', 'none', 'important');
        appSection.classList.add('hidden');
      }
      if (signinSection) {
        signinSection.style.setProperty('display', 'flex', 'important');
        signinSection.classList.remove('hidden');
      }
      if (showcaseSection) {
        showcaseSection.style.setProperty('display', 'none', 'important');
        showcaseSection.classList.add('hidden');
      }
      tabSigninBtn?.classList.add('active');
      renderAuthActiveState();

      // Full screen mode for Sign In: remove window toolbar & footer chrome
      if (macToolbar) macToolbar.style.display = 'none';
      if (macFooter) macFooter.style.display = 'none';
      document.body.classList.add('auth-fullscreen');
      appWindow?.classList.add('auth-fullscreen');
      windowContent?.classList.add('auth-fullscreen');
    } else if (viewName === 'showcase') {
      if (appSection) {
        appSection.style.setProperty('display', 'none', 'important');
        appSection.classList.add('hidden');
      }
      if (signinSection) {
        signinSection.style.setProperty('display', 'none', 'important');
        signinSection.classList.add('hidden');
      }
      if (showcaseSection) {
        showcaseSection.style.setProperty('display', 'block', 'important');
        showcaseSection.classList.remove('hidden');
      }
      tabShowcaseBtn?.classList.add('active');
      if (macToolbar) macToolbar.style.display = '';
      if (macFooter) macFooter.style.display = '';
      document.body.classList.remove('auth-fullscreen');
      appWindow?.classList.remove('auth-fullscreen');
      windowContent?.classList.remove('auth-fullscreen');
    } else {
      if (appSection) {
        appSection.style.setProperty('display', 'flex', 'important');
        appSection.classList.remove('hidden');
      }
      if (signinSection) {
        signinSection.style.setProperty('display', 'none', 'important');
        signinSection.classList.add('hidden');
      }
      if (showcaseSection) {
        showcaseSection.style.setProperty('display', 'none', 'important');
        showcaseSection.classList.add('hidden');
      }
      tabAppBtn?.classList.add('active');
      if (macToolbar) macToolbar.style.display = '';
      if (macFooter) macFooter.style.display = '';
      document.body.classList.remove('auth-fullscreen');
      appWindow?.classList.remove('auth-fullscreen');
      windowContent?.classList.remove('auth-fullscreen');
      renderApp();
    }
  }
  window.switchView = switchView;

  function renderAuthActiveState() {
    const userEmail = (state.settings.userEmail || '').trim();
    const tabSigninLabel = document.getElementById('tab-signin-label');
    const accountPill = document.getElementById('account-profile-pill');
    const accountInitials = document.getElementById('account-avatar-initials');
    const accountDisplayName = document.getElementById('account-display-name');
    const backToAppBtn = document.getElementById('btn-back-to-app-from-signin');

    if (isAuthenticated()) {
      const initial = userEmail[0].toUpperCase();
      const displayName = userEmail.split('@')[0];

      if (tabSigninLabel) tabSigninLabel.textContent = 'Account';
      if (accountPill) {
        accountPill.style.display = 'inline-flex';
        if (accountInitials) accountInitials.textContent = initial;
        if (accountDisplayName) accountDisplayName.textContent = displayName;
      }
      if (backToAppBtn) backToAppBtn.style.display = 'inline-flex';
    } else {
      if (tabSigninLabel) tabSigninLabel.textContent = 'Sign In';
      if (accountPill) accountPill.style.display = 'none';
      if (backToAppBtn) backToAppBtn.style.display = 'none';
    }
  }

  // --- PWA Installation Banner Setup ---
  function setupPWAInstall() {
    const banner = document.getElementById('pwa-install-banner');
    const installBtn = document.getElementById('banner-install-btn');
    const dismissBtn = document.getElementById('banner-dismiss-btn');
    const isStandalone = window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;

    if (isStandalone) {
      if (banner) banner.style.display = 'none';
      return;
    }

    window.addEventListener('beforeinstallprompt', (e) => {
      e.preventDefault();
      state.deferredPrompt = e;
      if (banner) banner.classList.add('visible');
    });

    installBtn?.addEventListener('click', async () => {
      if (state.deferredPrompt) {
        state.deferredPrompt.prompt();
        const { outcome } = await state.deferredPrompt.userChoice;
        if (outcome === 'accepted') {
          if (banner) banner.classList.remove('visible');
        }
        state.deferredPrompt = null;
      } else {
        const isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent) && !window.MSStream;
        if (isIOS) {
          await showAlert({
            title: 'Install ProgList',
            message: 'To install ProgList on your iPhone / iPad:\n\n1. Tap the Share button in Safari toolbar.\n2. Select "Add to Home Screen".',
            buttonText: 'Got It',
            type: 'info'
          });
        } else {
          await showAlert({
            title: 'Install ProgList',
            message: 'You can install ProgList directly from your browser menu ("Install ProgList" or "Add to Apps").',
            buttonText: 'Got It',
            type: 'info'
          });
        }
      }
    });

    dismissBtn?.addEventListener('click', () => {
      if (banner) banner.classList.remove('visible');
    });

    window.addEventListener('appinstalled', () => {
      if (banner) banner.classList.remove('visible');
      showToast('ProgList installed successfully as PWA!');
    });
  }

  // --- Keyboard Shortcuts (macOS & iOS Parity) ---
  function setupKeyboardShortcuts() {
    window.addEventListener('keydown', (e) => {
      // Strict Auth Guard:
      // While unauthenticated or on the Sign In page, workspace shortcuts are strictly disabled!
      if (!isAuthenticated() || state.activeView === 'signin') {
        if (e.key === 'Escape') closeModals();
        return;
      }

      const isCmdOrCtrl = e.metaKey || e.ctrlKey;
      const paletteModal = document.getElementById('command-palette-modal');
      const isPaletteOpen = paletteModal && paletteModal.classList.contains('visible');

      // ⌘K / Ctrl+K opens or toggles the command palette from ANYWHERE (even inside inputs)
      // Matches physical KeyK or 'k' / 'κ' in Greek layout
      if (isCmdOrCtrl && (e.code === 'KeyK' || e.key.toLowerCase() === 'k' || e.key === 'κ' || e.key === 'Κ')) {
        e.preventDefault();
        toggleCommandPalette();
        return;
      }

      // If Command Palette is open, handle its navigation & dismissal keys
      if (isPaletteOpen) {
        if (e.key === 'Escape') {
          e.preventDefault();
          closeCommandPalette();
          return;
        } else if (e.key === 'ArrowDown') {
          e.preventDefault();
          navigateCommandPalette(1);
          return;
        } else if (e.key === 'ArrowUp') {
          e.preventDefault();
          navigateCommandPalette(-1);
          return;
        } else if (e.key === 'Enter') {
          e.preventDefault();
          executeSelectedCommandPaletteItem();
          return;
        }
        // Let user type into the input field
        return;
      }

      // Escape: first close open picker if any, otherwise close modal
      if (e.key === 'Escape') {
        const openPicker = document.querySelector('.apple-picker-wrapper.open');
        if (openPicker) {
          openPicker.classList.remove('open');
          return;
        }
        closeModals();
        return;
      }

      const isInput = ['INPUT', 'TEXTAREA', 'SELECT'].includes(e.target.tagName) || !!e.target.closest('input, textarea, select');
      const isContentEditable = e.target.isContentEditable || !!e.target.closest('[contenteditable="true"]');

      // ⌘Enter or Ctrl+Enter: submit active form if modal is open
      if (isCmdOrCtrl && e.key === 'Enter') {
        const newTaskModal = document.getElementById('new-task-modal');
        if (newTaskModal && newTaskModal.classList.contains('visible')) {
          e.preventDefault();
          document.getElementById('form-new-task')?.requestSubmit();
          return;
        }
        const editTaskModal = document.getElementById('edit-task-modal');
        if (editTaskModal && (editTaskModal.classList.contains('visible') || editTaskModal.classList.contains('open'))) {
          e.preventDefault();
          saveDrawerTitle();
          saveDrawerDetails();
          closeModals();
          return;
        }
      }

      // "C" shortcut: open Quick Task Creator (Linear standard)
      // Checks physical key (e.code === 'KeyC') across ALL keyboard layouts (e.g. Greek where key produces 'ψ')
      const isPhysicalKeyC = e.code === 'KeyC' || e.key === 'c' || e.key === 'C' || e.key === 'ψ' || e.key === 'Ψ';
      if (
        !isCmdOrCtrl &&
        !e.altKey &&
        isPhysicalKeyC &&
        !isInput &&
        !isContentEditable &&
        !document.querySelector('.modal-overlay.visible')
      ) {
        e.preventDefault();
        openNewTaskModal();
        return;
      }

      if (isCmdOrCtrl && (e.code === 'KeyN' || e.key.toLowerCase() === 'n' || e.key === 'τ' || e.key === 'Τ') && !e.shiftKey) {
        e.preventDefault();
        openNewTaskModal();
      } else if (isCmdOrCtrl && (e.code === 'KeyN' || e.key.toLowerCase() === 'n' || e.key === 'τ' || e.key === 'Τ') && e.shiftKey) {
        e.preventDefault();
        openNewProjectModal();
      } else if (isCmdOrCtrl && (e.code === 'KeyR' || e.key.toLowerCase() === 'r' || e.key === 'ρ' || e.key === 'Ρ')) {
        e.preventDefault();
        syncWithCloud();
      } else if (isCmdOrCtrl && (e.code === 'KeyF' || e.key.toLowerCase() === 'f' || e.key === 'φ' || e.key === 'Φ') && !isInput) {
        e.preventDefault();
        const searchInput = document.getElementById('project-task-search-input') || document.getElementById('all-task-search-input') || document.getElementById('folder-search-input');
        searchInput?.focus();
        searchInput?.select();
      } else if (isCmdOrCtrl && (e.code === 'KeyB' || e.key.toLowerCase() === 'b' || e.key === 'β' || e.key === 'Β') && !isInput) {
        e.preventDefault();
        document.getElementById('sidebar-toggle-btn')?.click();
      } else if (isCmdOrCtrl && (e.key === '1' || e.code === 'Digit1') && !isInput && !isContentEditable) {
        e.preventDefault();
        setTaskViewMode('list');
      } else if (isCmdOrCtrl && (e.key === '2' || e.code === 'Digit2') && !isInput && !isContentEditable) {
        e.preventDefault();
        setTaskViewMode('board');
      } else if (isCmdOrCtrl && (e.key === '3' || e.code === 'Digit3') && !isInput) {
        e.preventDefault();
        selectView('account');
      }

      // =====================================================================
      // LINEAR TRIAGE REVIEW KEYBOARD SPEED (E = Accept, X = Decline, J/K / Arrows)
      // =====================================================================
      const isTriageView = state.sidebarSelection && state.sidebarSelection.type === 'triage';
      if (isTriageView && !isInput && !isContentEditable && !document.querySelector('.modal-overlay.visible')) {
        const isPhysicalKeyE = e.code === 'KeyE' || e.key === 'e' || e.key === 'E' || e.key === 'ε' || e.key === 'Ε';
        const isPhysicalKeyX = e.code === 'KeyX' || e.key === 'x' || e.key === 'X' || e.key === 'χ' || e.key === 'Χ';
        const isPhysicalKeyJ = e.code === 'KeyJ' || e.key === 'j' || e.key === 'J' || e.key === 'ξ' || e.key === 'Ξ' || e.key === 'ArrowDown';
        const isPhysicalKeyK = (e.code === 'KeyK' || e.key === 'k' || e.key === 'K' || e.key === 'κ' || e.key === 'Κ' || e.key === 'ArrowUp') && !isCmdOrCtrl;

        // "E": Accept & Move to Project
        if (isPhysicalKeyE && !isCmdOrCtrl && !e.altKey) {
          e.preventDefault();
          if (state.activeTriageTaskId) {
            acceptTriageTask(state.activeTriageTaskId);
          }
          return;
        }

        // "X": Decline / Mark as Duplicate
        if (isPhysicalKeyX && !isCmdOrCtrl && !e.altKey) {
          e.preventDefault();
          if (state.activeTriageTaskId) {
            declineTriageTask(state.activeTriageTaskId);
          }
          return;
        }

        // "J" / Down Arrow: Navigate next triage item
        if (isPhysicalKeyJ && !isCmdOrCtrl && !e.altKey) {
          e.preventDefault();
          navigateTriage(1);
          return;
        }

        // "K" / Up Arrow: Navigate previous triage item
        if (isPhysicalKeyK && !isCmdOrCtrl && !e.altKey) {
          e.preventDefault();
          navigateTriage(-1);
          return;
        }
      }

      // Linear-Grade Keyboard Navigation (linear.app Standard: J, K, S, P, Space/Enter, Delete)
      if (!isInput && !isContentEditable && !document.querySelector('.modal-overlay.visible')) {
        const rows = Array.from(document.querySelectorAll('.linear-task-row'));

        // J / ArrowDown -> Focus Next Task Row
        if (e.code === 'KeyJ' || e.key === 'j' || e.key === 'J' || e.key === 'ξ' || e.key === 'Ξ' || e.key === 'ArrowDown') {
          if (rows.length > 0) {
            e.preventDefault();
            closeLinearPopovers();
            let currentIndex = rows.findIndex((r) => r.getAttribute('data-task-id') === state.focusedTaskId);
            let nextIndex = currentIndex + 1;
            if (nextIndex >= rows.length) nextIndex = 0;
            const nextRow = rows[nextIndex];
            state.focusedTaskId = nextRow.getAttribute('data-task-id');
            updateFocusedTaskRow();
            nextRow.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
            return;
          }
        }

        // K / ArrowUp -> Focus Previous Task Row
        if (e.code === 'KeyK' || e.key === 'k' || e.key === 'K' || e.key === 'κ' || e.key === 'Κ' || e.key === 'ArrowUp') {
          if (rows.length > 0) {
            e.preventDefault();
            closeLinearPopovers();
            let currentIndex = rows.findIndex((r) => r.getAttribute('data-task-id') === state.focusedTaskId);
            let prevIndex = currentIndex - 1;
            if (prevIndex < 0) prevIndex = rows.length - 1;
            const prevRow = rows[prevIndex];
            state.focusedTaskId = prevRow.getAttribute('data-task-id');
            updateFocusedTaskRow();
            prevRow.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
            return;
          }
        }

        // S -> Quick Status Popover or Cycle Status on Focused Task
        if ((e.code === 'KeyS' || e.key === 's' || e.key === 'S' || e.key === 'σ' || e.key === 'Σ' || e.key === 'ς') && state.focusedTaskId) {
          e.preventDefault();
          const focusedRow = document.querySelector(`.linear-task-row[data-task-id="${state.focusedTaskId}"]`);
          if (focusedRow) {
            const btn = focusedRow.querySelector('[data-linear-status-btn]');
            if (state.activePopover && state.activePopover.type === 'status' && state.activePopover.taskId === state.focusedTaskId) {
              const cycleOrder = ['pending', 'inProgress', 'completed', 'cancelled'];
              const task = state.tasks.find(t => t.id === state.focusedTaskId);
              const curIdx = cycleOrder.indexOf(task?.statusRaw || 'pending');
              const nextStatus = cycleOrder[(curIdx + 1) % cycleOrder.length];
              setTaskStatus(state.focusedTaskId, nextStatus);
              if (btn) openStatusPopover(state.focusedTaskId, btn);
            } else {
              if (btn) openStatusPopover(state.focusedTaskId, btn);
            }
          }
          return;
        }

        // P -> Quick Priority Popover or Cycle Priority on Focused Task
        if ((e.code === 'KeyP' || e.key === 'p' || e.key === 'P' || e.key === 'π' || e.key === 'Π') && state.focusedTaskId) {
          e.preventDefault();
          const focusedRow = document.querySelector(`.linear-task-row[data-task-id="${state.focusedTaskId}"]`);
          if (focusedRow) {
            const btn = focusedRow.querySelector('[data-linear-priority-btn]');
            if (state.activePopover && state.activePopover.type === 'priority' && state.activePopover.taskId === state.focusedTaskId) {
              const cycleOrder = ['none', 'low', 'medium', 'high', 'urgent'];
              const task = state.tasks.find(t => t.id === state.focusedTaskId);
              const curIdx = cycleOrder.indexOf((task?.priorityRaw || 'none').toLowerCase());
              const nextPrio = cycleOrder[(curIdx + 1) % cycleOrder.length];
              setTaskPriority(state.focusedTaskId, nextPrio);
              if (btn) openPriorityPopover(state.focusedTaskId, btn);
            } else {
              if (btn) openPriorityPopover(state.focusedTaskId, btn);
            }
          }
          return;
        }

        // Space or Enter -> Open Edit Modal for Focused Task
        if ((e.key === ' ' || e.key === 'Enter') && state.focusedTaskId) {
          e.preventDefault();
          closeLinearPopovers();
          openEditModal(state.focusedTaskId);
          return;
        }

        // Backspace or Delete -> Delete Focused Task
        if ((e.key === 'Delete' || e.key === 'Backspace') && state.focusedTaskId) {
          e.preventDefault();
          closeLinearPopovers();
          const taskIdToDelete = state.focusedTaskId;
          state.focusedTaskId = null;
          deleteTask(taskIdToDelete);
          return;
        }
      }
    });
  }

  // --- Service Worker Registration & Automatic In-Place PWA Updates ---
  function registerServiceWorker() {
    if (!('serviceWorker' in navigator)) return;

    let activeRegistration = null;
    let refreshing = false;

    const triggerSWUpdate = () => {
      if (!activeRegistration) return;
      try {
        activeRegistration.update();
        if (activeRegistration.waiting) {
          activeRegistration.waiting.postMessage({ type: 'SKIP_WAITING' });
        }
      } catch (e) {}
    };

    const startRegistration = () => {
      navigator.serviceWorker
        .register('./sw.js', { updateViaCache: 'none' })
        .then((registration) => {
          activeRegistration = registration;
          console.log('[ProgList SW] Registered with scope:', registration.scope);

          if (registration.waiting) {
            registration.waiting.postMessage({ type: 'SKIP_WAITING' });
          }

          triggerSWUpdate();

          registration.addEventListener('updatefound', () => {
            const newWorker = registration.installing;
            if (newWorker) {
              newWorker.addEventListener('statechange', () => {
                if (newWorker.state === 'installed' && navigator.serviceWorker.controller) {
                  console.log('[ProgList SW] New version installed, activating update...');
                  newWorker.postMessage({ type: 'SKIP_WAITING' });
                }
              });
            }
          });
        })
        .catch((err) => {
          console.warn('[ProgList SW] Registration failed:', err);
        });

      navigator.serviceWorker.addEventListener('controllerchange', () => {
        if (!refreshing) {
          refreshing = true;
          window.location.reload();
        }
      });

      // Automatically check for PWA updates whenever user resumes/opens the app on iOS
      document.addEventListener('visibilitychange', () => {
        if (document.visibilityState === 'visible') {
          triggerSWUpdate();
        }
      });
      window.addEventListener('pageshow', triggerSWUpdate);
      window.addEventListener('focus', triggerSWUpdate);
    };

    if (document.readyState === 'complete') {
      startRegistration();
    } else {
      window.addEventListener('load', startRegistration);
    }
  }

  // --- Event Listeners Initialization ---
  function initEventListeners() {
    // Top-level View Switcher Tabs & Links
    document.getElementById('view-app-btn')?.addEventListener('click', () => switchView('app'));
    document.getElementById('view-signin-btn')?.addEventListener('click', () => switchView('signin'));
    document.getElementById('view-showcase-btn')?.addEventListener('click', () => switchView('showcase'));
    document.getElementById('account-profile-pill')?.addEventListener('click', () => selectView('account'));
    document.getElementById('sidebar-profile-card')?.addEventListener('click', () => selectView('account'));
    document.getElementById('nav-item-showcase')?.addEventListener('click', () => switchView('showcase'));
    document.getElementById('btn-back-to-app-from-signin')?.addEventListener('click', (e) => {
      e.preventDefault();
      if (!isAuthenticated()) {
        showToast('Please sign in to access your workspace');
        return;
      }
      history.replaceState(null, '', window.location.pathname);
      switchView('app');
    });
    document.getElementById('btn-explore-demo-workspace')?.addEventListener('click', (e) => {
      e.preventDefault();
      state.activeView = 'app';
      saveLocalState();
      switchView('app');
      hapticFeedback();
    });
    document.getElementById('btn-back-to-app-from-showcase')?.addEventListener('click', (e) => {
      e.preventDefault();
      if (!isAuthenticated()) {
        switchView('signin');
        return;
      }
      history.replaceState(null, '', window.location.pathname);
      switchView('app');
    });

    // Features Section Bottom CTA (Item 2: Single Continue with GitHub button)
    document.getElementById('btn-showcase-bottom-github')?.addEventListener('click', (e) => {
      e.preventDefault();
      hapticFeedback();
      switchView('signin');
      setTimeout(() => {
        document.getElementById('btn-auth-github')?.click();
      }, 100);
    });

    // Shortcuts Details Toggle in Showcase (Item 4: View shortcut reference)
    document.getElementById('btn-view-shortcuts-detail')?.addEventListener('click', (e) => {
      e.preventDefault();
      const container = document.getElementById('shortcuts-detail-container');
      if (container) {
        container.style.display = container.style.display === 'none' || !container.style.display ? 'block' : 'none';
      }
    });
    document.getElementById('btn-close-shortcuts-detail')?.addEventListener('click', (e) => {
      e.preventDefault();
      const container = document.getElementById('shortcuts-detail-container');
      if (container) container.style.display = 'none';
    });

    window.addEventListener('hashchange', () => {
      const h = (window.location.hash || '').replace('#', '').toLowerCase();
      if (h === 'signin' || h === 'showcase') {
        switchView(h);
      } else {
        if (!isAuthenticated()) {
          switchView('signin');
        } else {
          switchView('app');
        }
      }
    });

    // Sidebar Toggle (Mobile Drawer & Desktop Column Collapse)
    document.getElementById('sidebar-toggle-btn')?.addEventListener('click', () => {
      const isMobileMode = window.innerWidth <= 768 || document.body.classList.contains('device-mobile-preview');
      if (isMobileMode) {
        state.mobileNavLevel = state.mobileNavLevel === 'sidebar' ? 'detail' : 'sidebar';
        updateLayoutResponsiveness();
      } else {
        const splitLayout = document.getElementById('pwa-split-layout');
        splitLayout?.classList.toggle('sidebar-collapsed');
      }
    });

    // Mobile Sidebar Close Button
    document.getElementById('btn-sidebar-mobile-close')?.addEventListener('click', (e) => {
      e.stopPropagation();
      state.mobileNavLevel = 'detail';
      updateLayoutResponsiveness();
    });

    // Back button in Detail Header
    document.getElementById('detail-back-btn')?.addEventListener('click', () => {
      if (state.sidebarSelection && state.sidebarSelection.type === 'project') {
        // Pop project -> folder
        const proj = state.projects.find((p) => p.fullName === state.sidebarSelection.repoFullName);
        const parentFolderId = proj?.folderId || LOCAL_FOLDER_ID;
        state.sidebarSelection = { type: 'folder', folderId: parentFolderId };
        renderApp();
      } else if (state.sidebarSelection && (state.sidebarSelection.type === 'insights' || state.sidebarSelection.type === 'account' || state.sidebarSelection.type === 'allTasks' || state.sidebarSelection.type === 'githubHub' || state.sidebarSelection.type === 'cycles' || state.sidebarSelection.type === 'roadmaps')) {
        state.sidebarSelection = { type: 'folder', folderId: LOCAL_FOLDER_ID };
        state.mobileNavLevel = 'sidebar';
        saveLocalState();
        renderApp();
      } else {
        // Pop folder -> sidebar overview
        state.mobileNavLevel = 'sidebar';
        updateLayoutResponsiveness();
      }
    });

    // Sidebar Views Click
    document.getElementById('nav-item-triage')?.addEventListener('click', () => selectView('triage'));
    document.getElementById('nav-item-insights')?.addEventListener('click', () => selectView('insights'));
    document.getElementById('nav-item-all-tasks')?.addEventListener('click', () => selectView('allTasks'));
    document.getElementById('nav-item-github-hub')?.addEventListener('click', () => selectView('githubHub'));
    document.getElementById('nav-item-cycles')?.addEventListener('click', () => selectView('cycles'));
    document.getElementById('nav-item-roadmaps')?.addEventListener('click', () => selectView('roadmaps'));

    // Drawer Triage Toggle Button
    document.getElementById('drawer-btn-toggle-triage')?.addEventListener('click', () => {
      if (!state.editingTaskId) return;
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (!task) return;
      task.isTriage = !task.isTriage;
      if (task.isTriage) {
        task.triageSource = task.triageSource || 'User Moved';
        task.triageAuthor = task.triageAuthor || (state.userProfile.fullName || 'User');
      }
      updateTask(task.id, { isTriage: task.isTriage, triageSource: task.triageSource, triageAuthor: task.triageAuthor });
      const triageBtn = document.getElementById('drawer-btn-toggle-triage');
      const triageBtnText = document.getElementById('drawer-triage-btn-text');
      if (triageBtn && triageBtnText) {
        triageBtnText.textContent = task.isTriage ? 'In Triage (Remove)' : 'Move to Triage';
        triageBtn.classList.toggle('active', task.isTriage);
      }
      showToast(task.isTriage ? 'Task moved to Triage / Inbox queue' : 'Task removed from Triage');
    });

    // Sidebar Action Buttons
    document.getElementById('btn-sidebar-add-project')?.addEventListener('click', openNewProjectModal);
    document.getElementById('btn-sidebar-new-folder')?.addEventListener('click', openNewFolderModal);

    // Sidebar Search Input
    document.getElementById('sidebar-search-input')?.addEventListener('input', (e) => {
      state.filters.sidebarSearch = e.target.value;
      renderSidebar();
    });

    // Global Action Buttons
    document.getElementById('sync-now-btn')?.addEventListener('click', () => syncWithCloud());
    document.getElementById('btn-open-settings')?.addEventListener('click', openSettingsModal);

    // Repo Access Modal Actions
    document.getElementById('repo-access-search-input')?.addEventListener('input', (e) => {
      renderRepoAccessList(e.target.value);
    });

    document.getElementById('btn-refresh-gh-repos')?.addEventListener('click', () => {
      const activeGh = (state.gitHubAccounts || []).find((a) => a.isActive) || (state.gitHubAccounts && state.gitHubAccounts[0]);
      const username = (currentModalAccountFilter && currentModalAccountFilter !== 'all')
        ? currentModalAccountFilter
        : (activeGh ? activeGh.username : '');
      if (username) {
        fetchGitHubReposForUser(username, true);
      } else {
        showToast('No active GitHub account to refresh');
      }
    });

    document.getElementById('btn-manual-add-repo')?.addEventListener('click', async () => {
      const input = await showPrompt({
        title: 'Add Repository',
        message: 'Enter repository name (e.g. username/repository):',
        placeholder: 'username/repository',
        confirmText: 'Add Repository',
        cancelText: 'Cancel'
      });
      if (!input || !input.trim()) return;
      let repoName = input.trim();
      if (!repoName.includes('/')) {
        const activeGh = (state.gitHubAccounts || []).find((a) => a.isActive) || (state.gitHubAccounts && state.gitHubAccounts[0]);
        if (!activeGh || !activeGh.username) {
          showToast('Please enter full repository name (username/repo)');
          return;
        }
        repoName = `${activeGh.username}/${repoName}`;
      }
      toggleRepoAccess(repoName, true);
    });

    document.getElementById('btn-done-repo-access')?.addEventListener('click', () => {
      closeModals();
      showToast('Repository access settings updated');
    });

    // Modals Close & Cancel Buttons
    document.querySelectorAll('[id^="btn-close-"], [id^="btn-cancel-"]').forEach((btn) => {
      btn.addEventListener('click', closeModals);
    });

    document.querySelectorAll('.modal-overlay').forEach((modal) => {
      modal.addEventListener('click', (e) => {
        if (e.target === modal) closeModals();
      });
    });

    // Command Palette Event Listeners
    const cmdInput = document.getElementById('command-palette-input');
    cmdInput?.addEventListener('input', (e) => {
      commandPaletteSelectedIndex = 0;
      renderCommandPaletteResults(e.target.value);
    });

    document.getElementById('sidebar-cmd-k-trigger')?.addEventListener('click', (e) => {
      e.preventDefault();
      openCommandPalette();
    });

    document.getElementById('btn-close-command-palette')?.addEventListener('click', (e) => {
      e.preventDefault();
      closeCommandPalette();
    });

    document.getElementById('command-palette-modal')?.addEventListener('click', (e) => {
      if (e.target === document.getElementById('command-palette-modal')) {
        closeCommandPalette();
      }
    });

    // Command Palette Mobile Swipe-Down to Dismiss (< 768px Drawer)
    const cmdBox = document.querySelector('.cmd-palette-box');
    const cmdResults = document.getElementById('command-palette-results');
    let touchStartY = 0;
    let touchStartX = 0;
    let isTrackingSwipe = false;

    cmdBox?.addEventListener('touchstart', (e) => {
      if (window.innerWidth > 768) return;
      const touch = e.touches[0];
      touchStartY = touch.clientY;
      touchStartX = touch.clientX;
      const targetIsTop = e.target.closest('.cmd-palette-sheet-handle') || e.target.closest('.cmd-palette-input-wrap');
      const resultsAtTop = !cmdResults || cmdResults.scrollTop <= 0;
      isTrackingSwipe = targetIsTop || resultsAtTop;
    }, { passive: true });

    cmdBox?.addEventListener('touchmove', (e) => {
      if (!isTrackingSwipe || window.innerWidth > 768) return;
      const touch = e.touches[0];
      const diffY = touch.clientY - touchStartY;
      const diffX = Math.abs(touch.clientX - touchStartX);
      if (cmdResults && cmdResults.scrollTop > 0) {
        isTrackingSwipe = false;
        return;
      }
      if (diffY > 10 && diffY > diffX && (!cmdResults || cmdResults.scrollTop <= 0)) {
        // Active pull down
      }
    }, { passive: true });

    cmdBox?.addEventListener('touchend', (e) => {
      if (!isTrackingSwipe || window.innerWidth > 768) return;
      const touch = e.changedTouches[0];
      const diffY = touch.clientY - touchStartY;
      const diffX = Math.abs(touch.clientX - touchStartX);
      if (diffY > 60 && diffY > diffX * 1.4 && (!cmdResults || cmdResults.scrollTop <= 0)) {
        closeCommandPalette();
      }
      isTrackingSwipe = false;
    }, { passive: true });

    // Close Linear Popovers when clicking outside
    document.addEventListener('click', (e) => {
      if (!e.target.closest('.linear-popover') && !e.target.closest('[data-linear-status-btn]') && !e.target.closest('[data-linear-priority-btn]')) {
        closeLinearPopovers();
      }
    });

    // Close Project Context Menu on backdrop/overlay click, contextmenu on backdrop, or viewport resize
    const projectCtxOverlay = document.getElementById('project-context-overlay');
    projectCtxOverlay?.addEventListener('click', (e) => {
      if (e.target === projectCtxOverlay) {
        closeProjectContextMenu();
      }
    });
    projectCtxOverlay?.addEventListener('contextmenu', (e) => {
      if (e.target === projectCtxOverlay) {
        e.preventDefault();
        closeProjectContextMenu();
      }
    });
    window.addEventListener('resize', closeProjectContextMenu, { passive: true });

    // Form: New Task Submit (Linear Quick Task Creator with "Create more")
    document.getElementById('form-new-task')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const titleInput = document.getElementById('new-task-title');
      const detailsInput = document.getElementById('new-task-details');
      const title = titleInput ? titleInput.value.trim() : '';
      if (!title) {
        titleInput?.focus();
        return;
      }

      const categoryRaw = document.getElementById('new-task-category')?.value || 'feature';
      const priorityRaw = document.getElementById('new-task-priority')?.value || 'low';
      const statusRaw = document.getElementById('new-task-status')?.value || 'pending';
      const repoFullName = document.getElementById('new-task-project')?.value || getActiveOrFirstRepoName();
      const cycleId = document.getElementById('new-task-cycle')?.value || getCurrentCycle()?.id || null;

      const isTriage = document.getElementById('new-task-is-triage')?.checked || (state.sidebarSelection && state.sidebarSelection.type === 'triage');

      createTask({
        title,
        taskDetails: detailsInput ? detailsInput.value.trim() : '',
        categoryRaw,
        priorityRaw,
        statusRaw,
        repoFullName,
        cycleId,
        isTriage
      });

      // Reset AI duplicate hint on submit
      const dupHint = document.getElementById('new-task-duplicate-hint');
      if (dupHint) dupHint.style.display = 'none';
      activeDuplicateTaskId = null;
      duplicateDismissedForTitle = null;

      const createMore = document.getElementById('new-task-create-more')?.checked;
      if (createMore) {
        if (titleInput) titleInput.value = '';
        if (detailsInput) detailsInput.value = '';
        setTimeout(() => {
          titleInput?.focus();
        }, 40);
        showToast('Task created! Ready for next task');
      } else {
        closeModals();
      }
    });

    // Linear AI Feature 1: Realtime Duplicate Detection
    document.getElementById('new-task-title')?.addEventListener('input', () => {
      checkDuplicateTask();
    });

    function openExistingDuplicateTask() {
      if (!activeDuplicateTaskId) return;
      const targetId = activeDuplicateTaskId;
      const targetTask = state.tasks.find(t => t.id === targetId);
      closeModals();
      setTimeout(() => {
        openEditModal(targetId);
        showToast(`Opened existing task: ${targetTask ? targetTask.title : ''}`);
      }, 100);
    }

    document.getElementById('btn-view-duplicate-task')?.addEventListener('click', (e) => {
      e.preventDefault();
      openExistingDuplicateTask();
    });

    document.getElementById('duplicate-hint-title')?.addEventListener('click', (e) => {
      e.preventDefault();
      openExistingDuplicateTask();
    });

    document.getElementById('btn-dismiss-duplicate-hint')?.addEventListener('click', (e) => {
      e.preventDefault();
      const titleInput = document.getElementById('new-task-title');
      if (titleInput) duplicateDismissedForTitle = titleInput.value.trim();
      const hint = document.getElementById('new-task-duplicate-hint');
      if (hint) hint.style.display = 'none';
      activeDuplicateTaskId = null;
    });

    // Linear AI Feature 2: AI Auto-Breakdown into Sub-tasks
    document.getElementById('btn-ai-auto-breakdown')?.addEventListener('click', () => {
      const titleInput = document.getElementById('new-task-title');
      const detailsInput = document.getElementById('new-task-details');
      const btn = document.getElementById('btn-ai-auto-breakdown');
      const categoryRaw = document.getElementById('new-task-category')?.value || 'feature';

      const title = titleInput ? titleInput.value.trim() : '';
      if (!title || title.length < 2) {
        showToast('Please enter a task title first to auto-breakdown');
        titleInput?.focus();
        hapticFeedback();
        return;
      }

      if (btn) {
        btn.classList.add('generating');
        const textSpan = btn.querySelector('.ai-breakdown-text');
        if (textSpan) textSpan.textContent = 'Generating...';
      }

      hapticFeedback();

      setTimeout(() => {
        const subtasks = generateSubtasksForTitle(title, categoryRaw);
        if (detailsInput && subtasks.length > 0) {
          const currentVal = detailsInput.value.trim();
          if (!currentVal) {
            detailsInput.value = subtasks.join('\n');
          } else {
            detailsInput.value = `${currentVal}\n\n### Sub-tasks\n${subtasks.join('\n')}`;
          }
          detailsInput.focus();
          detailsInput.selectionStart = detailsInput.value.length;
          detailsInput.selectionEnd = detailsInput.value.length;
        }

        if (btn) {
          btn.classList.remove('generating');
          const textSpan = btn.querySelector('.ai-breakdown-text');
          if (textSpan) textSpan.textContent = 'Auto-breakdown';
        }

        hapticFeedback();
        showToast(`AI generated ${subtasks.length} sub-tasks`);
      }, 300);
    });

    // Linear Task Detail Slide-Over Drawer Listeners
    const drawerTitleInput = document.getElementById('edit-task-title');
    drawerTitleInput?.addEventListener('input', () => {
      autoResizeDrawerTitle();
      triggerDrawerTitleAutoSave();
    });
    drawerTitleInput?.addEventListener('blur', () => {
      saveDrawerTitle();
    });
    drawerTitleInput?.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && !e.shiftKey) {
        e.preventDefault();
        document.getElementById('edit-task-details')?.focus();
      }
    });

    const drawerDetailsInput = document.getElementById('edit-task-details');
    drawerDetailsInput?.addEventListener('input', () => {
      triggerDrawerDetailsAutoSave();
    });
    drawerDetailsInput?.addEventListener('blur', () => {
      saveDrawerDetails();
    });

    document.getElementById('drawer-tab-write')?.addEventListener('click', () => switchDrawerTab('write'));
    document.getElementById('drawer-tab-preview')?.addEventListener('click', () => switchDrawerTab('preview'));

    document.querySelectorAll('#drawer-md-tools [data-insert]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const type = btn.getAttribute('data-insert');
        if (type) insertMarkdownSnippet(type);
      });
    });

    // Interactive checklist checkbox toggling in Markdown preview
    document.getElementById('drawer-markdown-render')?.addEventListener('change', (e) => {
      if (!e.target.classList.contains('md-task-checkbox')) return;
      if (!state.editingTaskId) return;

      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (!task) return;

      const lineIdx = parseInt(e.target.getAttribute('data-line-idx'), 10);
      if (isNaN(lineIdx)) return;

      const lines = (task.taskDetails || '').split('\n');
      if (lineIdx >= 0 && lineIdx < lines.length) {
        const isChecked = e.target.checked;
        if (isChecked) {
          lines[lineIdx] = lines[lineIdx].replace(/\[\s*\]/, '[x]');
        } else {
          lines[lineIdx] = lines[lineIdx].replace(/\[[xX]\]/, '[ ]');
        }
        task.taskDetails = lines.join('\n');
        const detailsInput = document.getElementById('edit-task-details');
        if (detailsInput) detailsInput.value = task.taskDetails;
        updateTask(task.id, { taskDetails: task.taskDetails }, false);
        refreshDrawerPreview();
        hapticFeedback();
      }
    });

    // Properties Sidebar Change Listeners (Status, Priority, Category, Project, Due Date, Issue Number)
    document.getElementById('edit-task-status')?.addEventListener('change', (e) => {
      if (!state.editingTaskId) return;
      updateTask(state.editingTaskId, { statusRaw: e.target.value }, false);
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (task) {
        updateDrawerIssueBadgeAndLink(task.gitHubIssueNumber, task.repoFullName);
      }
      hapticFeedback();
    });

    document.getElementById('edit-task-priority')?.addEventListener('change', (e) => {
      if (!state.editingTaskId) return;
      updateTask(state.editingTaskId, { priorityRaw: e.target.value }, false);
      hapticFeedback();
    });

    document.getElementById('edit-task-category')?.addEventListener('change', (e) => {
      if (!state.editingTaskId) return;
      updateTask(state.editingTaskId, { categoryRaw: e.target.value }, false);
      hapticFeedback();
    });

    document.getElementById('edit-task-project')?.addEventListener('change', (e) => {
      if (!state.editingTaskId) return;
      const newProject = e.target.value;
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      const newIdentifier = getNextTaskIdentifier(newProject);
      updateTask(state.editingTaskId, { repoFullName: newProject, identifier: newIdentifier }, false);
      const projBadge = document.getElementById('drawer-project-badge-text');
      if (projBadge) projBadge.textContent = newProject || 'Project';
      const idEl = document.getElementById('drawer-identifier-code');
      if (idEl) idEl.textContent = newIdentifier;
      const mobileIdEl = document.getElementById('drawer-mobile-code');
      if (mobileIdEl) mobileIdEl.textContent = newIdentifier;
      const branchEl = document.getElementById('drawer-branch-preview');
      if (branchEl && task) {
        branchEl.textContent = getTaskBranchName(task);
        branchEl.title = `git checkout -b ${getTaskBranchName(task)}`;
      }
      updateDrawerIssueBadgeAndLink(task ? task.gitHubIssueNumber : null, newProject);
    });

    document.getElementById('edit-task-cycle')?.addEventListener('change', (e) => {
      if (!state.editingTaskId) return;
      const newCycleId = e.target.value || null;
      updateTask(state.editingTaskId, { cycleId: newCycleId }, false);
      hapticFeedback();
    });

    // Drawer Git Branch Copy Handlers
    document.getElementById('drawer-btn-copy-branch')?.addEventListener('click', (e) => {
      if (!state.editingTaskId) return;
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (task) copyGitBranch(task, e.currentTarget);
    });

    document.getElementById('drawer-btn-identifier-copy')?.addEventListener('click', (e) => {
      if (!state.editingTaskId) return;
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (task) copyGitBranch(task, e.currentTarget);
    });

    document.getElementById('drawer-btn-prop-copy-branch')?.addEventListener('click', (e) => {
      if (!state.editingTaskId) return;
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (task) copyGitBranch(task, e.currentTarget);
    });

    const drawerDueDateInput = document.getElementById('edit-task-due-date');
    const drawerClearDateBtn = document.getElementById('drawer-btn-clear-date');

    drawerDueDateInput?.addEventListener('change', () => {
      if (!state.editingTaskId) return;
      const val = drawerDueDateInput.value;
      updateTask(state.editingTaskId, { dueDate: val || null }, false);
      if (drawerClearDateBtn) drawerClearDateBtn.style.display = val ? 'inline-flex' : 'none';
    });

    drawerClearDateBtn?.addEventListener('click', (e) => {
      e.preventDefault();
      if (!state.editingTaskId) return;
      if (drawerDueDateInput) drawerDueDateInput.value = '';
      drawerClearDateBtn.style.display = 'none';
      updateTask(state.editingTaskId, { dueDate: null }, false);
    });

    const drawerIssueInput = document.getElementById('edit-task-issue-number');
    drawerIssueInput?.addEventListener('input', () => {
      if (!state.editingTaskId) return;
      const raw = drawerIssueInput.value.trim();
      const num = raw ? parseInt(raw, 10) : null;
      updateTask(state.editingTaskId, { gitHubIssueNumber: num, gitHubIssueEnabled: !!(num && num > 0) }, false);
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      updateDrawerIssueBadgeAndLink(num, task ? task.repoFullName : null);
    });

    document.getElementById('drawer-btn-refresh-issue')?.addEventListener('click', () => {
      if (!state.editingTaskId) return;
      refreshSingleGitHubIssueStatus(state.editingTaskId, true);
    });

    document.getElementById('drawer-btn-copy-md')?.addEventListener('click', () => {
      if (!state.editingTaskId) return;
      const task = state.tasks.find((t) => t.id === state.editingTaskId);
      if (!task) return;

      let md = `- [${task.statusRaw === 'completed' ? 'x' : ' '}] ${task.title}`;
      if (task.repoFullName) md += ` (${task.repoFullName})`;
      if (task.gitHubIssueNumber) md += ` #${task.gitHubIssueNumber}`;
      if (task.taskDetails) md += `\n\n${task.taskDetails}`;

      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(md).then(() => showToast('Markdown reference copied!'));
      } else {
        const ta = document.createElement('textarea');
        ta.value = md;
        document.body.appendChild(ta);
        ta.select();
        document.execCommand('copy');
        document.body.removeChild(ta);
        showToast('Markdown reference copied!');
      }
    });

    // Delete Task in Slide-Over (Icon & Footer buttons)
    const handleDeleteCurrentTask = async () => {
      if (!state.editingTaskId) return;
      const confirmed = await showConfirm({
        title: 'Delete Task?',
        message: 'Are you sure you want to delete this task? This action cannot be undone.',
        confirmText: 'Delete',
        cancelText: 'Cancel',
        isDestructive: true,
        icon: 'danger'
      });
      if (confirmed) {
        deleteTask(state.editingTaskId);
        closeModals();
      }
    };
    document.getElementById('btn-delete-task')?.addEventListener('click', handleDeleteCurrentTask);
    document.getElementById('btn-delete-task-icon')?.addEventListener('click', handleDeleteCurrentTask);

    // Linear Mobile Top Navigation Bar Listeners (< 768px)
    document.getElementById('drawer-mobile-btn-back')?.addEventListener('click', () => {
      closeModals();
    });

    const mobileMoreBtn = document.getElementById('drawer-mobile-btn-more');
    const mobileDropdown = document.getElementById('drawer-mobile-menu-dropdown');

    mobileMoreBtn?.addEventListener('click', (e) => {
      e.stopPropagation();
      if (!mobileDropdown) return;
      const isOpen = mobileDropdown.style.display !== 'none';
      mobileDropdown.style.display = isOpen ? 'none' : 'flex';
      mobileMoreBtn.setAttribute('aria-expanded', String(!isOpen));
    });

    document.getElementById('drawer-mobile-item-copy-branch')?.addEventListener('click', () => {
      if (mobileDropdown) mobileDropdown.style.display = 'none';
      document.getElementById('drawer-btn-copy-branch')?.click();
    });

    document.getElementById('drawer-mobile-item-copy-md')?.addEventListener('click', () => {
      if (mobileDropdown) mobileDropdown.style.display = 'none';
      document.getElementById('drawer-btn-copy-md')?.click();
    });

    document.getElementById('drawer-mobile-item-delete')?.addEventListener('click', () => {
      if (mobileDropdown) mobileDropdown.style.display = 'none';
      document.getElementById('btn-delete-task')?.click();
    });

    document.addEventListener('click', (e) => {
      if (mobileDropdown && mobileDropdown.style.display !== 'none') {
        if (!e.target.closest('#drawer-mobile-menu-wrap')) {
          mobileDropdown.style.display = 'none';
          mobileMoreBtn?.setAttribute('aria-expanded', 'false');
        }
      }
    });

    // Form: New Project Submit
    document.getElementById('form-new-project')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const name = document.getElementById('new-project-name').value;
      if (!name.trim()) return;

      createProject({
        name,
        folderId: document.getElementById('new-project-folder').value,
        description: document.getElementById('new-project-desc').value,
        isLocal: document.getElementById('new-project-is-local').checked
      });

      closeModals();
    });

    // Form: New Folder Submit
    document.getElementById('form-new-folder')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const name = document.getElementById('new-folder-name').value;
      if (!name.trim()) return;

      createFolder({
        name,
        iconName: document.getElementById('new-folder-icon').value,
        colorHex: document.getElementById('new-folder-color').value
      });

      closeModals();
    });

    // Form: New Cycle Submit
    document.getElementById('form-new-cycle')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const name = document.getElementById('new-cycle-name')?.value.trim();
      const start = document.getElementById('new-cycle-start')?.value;
      const end = document.getElementById('new-cycle-end')?.value;
      const desc = document.getElementById('new-cycle-desc')?.value.trim();

      if (!name || !start || !end) return;

      createCycle(name, `${start}T00:00:00.000Z`, `${end}T23:59:59.999Z`, desc);
      closeModals();
      showToast(`Cycle "${name}" created successfully!`);
    });

    document.getElementById('btn-close-cycle-modal')?.addEventListener('click', closeModals);
    document.getElementById('btn-cancel-new-cycle')?.addEventListener('click', closeModals);

    // Form: Settings Submit
    document.getElementById('form-settings')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const rawUrl = document.getElementById('settings-firebase-url').value.trim();
      if (rawUrl && !rawUrl.startsWith('https://')) {
        showToast('Security Alert: Firebase Realtime Database URL must use HTTPS.');
        return;
      }
      state.settings.firebaseUrl = rawUrl;
      state.settings.userEmail = document.getElementById('settings-user-email').value.trim();
      const tokenInput = document.getElementById('settings-firebase-token');
      if (tokenInput) {
        state.settings.firebaseAuthToken = tokenInput.value.trim();
      }
      state.settings.autoSync = document.getElementById('settings-auto-sync').checked;
      saveLocalState();
      closeModals();
      showToast('Settings saved successfully!');
      syncWithCloud();
    });

    // Form: Roadmap Edit Submit & Actions
    document.getElementById('btn-close-roadmap-modal')?.addEventListener('click', closeRoadmapModal);
    document.getElementById('btn-cancel-roadmap-modal')?.addEventListener('click', closeRoadmapModal);
    document.getElementById('btn-add-milestone-row')?.addEventListener('click', addRoadmapModalMilestoneRow);

    document.getElementById('roadmap-project-select')?.addEventListener('change', (e) => {
      const proj = state.projects.find((p) => p.fullName === e.target.value);
      if (proj) {
        const eff = getProjectEffectiveRoadmapDates(proj);
        document.getElementById('roadmap-start-date').value = eff.startDate;
        document.getElementById('roadmap-target-date').value = eff.targetDate;
        document.getElementById('roadmap-status-select').value = eff.status;
        renderRoadmapModalMilestones(proj.milestones || []);
      }
    });

    document.getElementById('form-roadmap-edit')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const projFullName = document.getElementById('roadmap-project-select').value;
      const proj = state.projects.find((p) => p.fullName === projFullName);
      if (!proj) return;

      proj.startDate = document.getElementById('roadmap-start-date').value;
      proj.targetDate = document.getElementById('roadmap-target-date').value;
      proj.status = document.getElementById('roadmap-status-select').value;
      proj.hasCustomDates = true;

      const milestoneItems = [];
      document.querySelectorAll('#roadmap-milestones-list .roadmap-milestone-edit-item').forEach((item) => {
        const title = item.querySelector('.milestone-edit-title')?.value.trim();
        const date = item.querySelector('.milestone-edit-date')?.value;
        const completed = item.querySelector('.milestone-edit-completed')?.checked || false;
        const milestoneId = item.getAttribute('data-milestone-id') || safeUUID();
        const isGitHub = item.getAttribute('data-is-github') === 'true';
        const isRelease = item.getAttribute('data-is-release') === 'true';
        if (title && date) {
          milestoneItems.push({
            id: milestoneId,
            title,
            date,
            completed,
            isGitHub,
            isRelease
          });
        }
      });
      proj.milestones = milestoneItems;
      proj.updatedAt = new Date().toISOString();

      saveLocalState();
      closeRoadmapModal();
      triggerAutoSync();
      showToast(`Roadmap updated for "${proj.name}"!`);
      renderApp();
    });

    document.getElementById('roadmap-edit-modal')?.addEventListener('click', (e) => {
      if (e.target === document.getElementById('roadmap-edit-modal')) {
        closeRoadmapModal();
      }
    });

    // Toggle Alternative Sign-In Methods (Google, Apple, Email)
    document.getElementById('btn-toggle-alt-auth')?.addEventListener('click', (e) => {
      e.preventDefault();
      const container = document.getElementById('alt-auth-container');
      if (container) {
        const isHidden = container.style.display === 'none' || !container.style.display;
        container.style.display = isHidden ? 'block' : 'none';
        const toggleBtn = document.getElementById('btn-toggle-alt-auth');
        if (toggleBtn) {
          toggleBtn.textContent = isHidden ? 'Hide other sign-in options' : 'or sign in another way';
        }
      }
    });

    // Toggle Email/Password Form
    document.getElementById('btn-toggle-email-auth')?.addEventListener('click', (e) => {
      e.preventDefault();
      const form = document.getElementById('form-auth-credentials');
      if (form) {
        const isHidden = form.style.display === 'none' || !form.style.display;
        form.style.display = isHidden ? 'flex' : 'none';
        const toggleBtn = document.getElementById('btn-toggle-email-auth');
        if (toggleBtn) {
          const span = toggleBtn.querySelector('span');
          if (span) {
            span.textContent = isHidden ? 'Hide' : 'Email';
          } else {
            toggleBtn.textContent = isHidden ? 'Hide email sign in' : 'Sign in with email';
          }
        }
        if (isHidden) {
          document.getElementById('auth-identity-input')?.focus();
        }
      }
    });

    // Authentication Form Handlers (Sign In Section)
    document.getElementById('form-auth-credentials')?.addEventListener('submit', (e) => {
      e.preventDefault();
      const identity = (document.getElementById('auth-identity-input')?.value || '').trim();
      const password = (document.getElementById('auth-password-input')?.value || '').trim();

      if (!identity || !password) {
        showToast('Please enter your email/username and password');
        return;
      }

      const finalEmail = identity.includes('@') ? identity : `${identity}@proglist.dev`;
      initUserStateForEmail(finalEmail, identity, '', 'email');
      showToast(`Signed in successfully as ${identity}!`);
      setTimeout(() => switchView('app'), 250);
    });

    // --- Standard OAuth 2.0 Web Authentication Engine ---
    function getOAuthCallbackUrl() {
      const origin = window.location.origin;
      const path = window.location.pathname.replace(/\/[^/]*$/, '/oauth-callback.html');
      return `${origin}${path}`;
    }

    function openOAuthPopup(url, title, w = 520, h = 640) {
      const dualScreenLeft = window.screenLeft !== undefined ? window.screenLeft : window.screenX;
      const dualScreenTop = window.screenTop !== undefined ? window.screenTop : window.screenY;
      const width = window.innerWidth || document.documentElement.clientWidth || screen.width;
      const height = window.innerHeight || document.documentElement.clientHeight || screen.height;
      const left = ((width / 2) - (w / 2)) + dualScreenLeft;
      const top = ((height / 2) - (h / 2)) + dualScreenTop;

      // Call window.open() synchronously inside the user gesture (matches Firebase signInWithPopup)
      // so iOS Standalone PWA preserves window.opener and auto-closes the sheet on callback.
      let newWindow = null;
      try {
        newWindow = window.open(
          url,
          title,
          `scrollbars=yes,width=${w},height=${h},top=${top},left=${left},status=no,menubar=no,toolbar=no`
        );
      } catch (err) {
        newWindow = null;
      }

      if (!newWindow || newWindow.closed || typeof newWindow.closed === 'undefined') {
        // Fallback only when popups are strictly blocked
        window.location.assign(url);
        return null;
      }

      if (window.focus) newWindow.focus();
      return newWindow;
    }

    function initUserStateForEmail(email, name, avatarUrl = '', provider = 'email', idToken = '') {
      const cleanEmail = (email || '').trim().toLowerCase();
      state.settings.userEmail = cleanEmail;
      if (idToken) {
        state.settings.firebaseAuthToken = idToken;
      }
      const displayName = name || cleanEmail.split('@')[0];
      state.userProfile.fullName = displayName;
      const cleanedHandle = displayName.toLowerCase().replace(/[^a-z0-9_]/g, '') || cleanEmail.split('@')[0].toLowerCase().replace(/[^a-z0-9_]/g, '') || 'user';
      state.userProfile.userHandle = `@${cleanedHandle}`;
      if (avatarUrl) {
        state.userProfile.customAvatarUrl = avatarUrl;
      }

      const scopedTasksKey = getScopedStorageKey(STORAGE_KEYS.TASKS, cleanEmail);
      const scopedTasks = localStorage.getItem(scopedTasksKey);
      if (scopedTasks) {
        try { state.tasks = JSON.parse(scopedTasks); } catch (e) { state.tasks = []; }
        try { state.folders = JSON.parse(localStorage.getItem(getScopedStorageKey(STORAGE_KEYS.FOLDERS, cleanEmail))) || [...INITIAL_SEED_FOLDERS]; } catch (e) { state.folders = [...INITIAL_SEED_FOLDERS]; }
        try { state.projects = JSON.parse(localStorage.getItem(getScopedStorageKey(STORAGE_KEYS.PROJECTS, cleanEmail))) || [...INITIAL_SEED_PROJECTS]; } catch (e) { state.projects = [...INITIAL_SEED_PROJECTS]; }
        try { state.gitHubAccounts = JSON.parse(localStorage.getItem(getScopedStorageKey(STORAGE_KEYS.GITHUB_ACCOUNTS, cleanEmail))) || []; } catch (e) { state.gitHubAccounts = []; }
        try { state.gitHubDiscoveredRepos = JSON.parse(localStorage.getItem(getScopedStorageKey('proglist_discovered_repos', cleanEmail))) || []; } catch (e) { state.gitHubDiscoveredRepos = []; }
        const p = localStorage.getItem(getScopedStorageKey(STORAGE_KEYS.USER_PROFILE, cleanEmail));
        if (p) {
          try { state.userProfile = { ...state.userProfile, ...JSON.parse(p) }; } catch (e) {}
        }
        sanitizeUnconnectedLegacyGitHubSeed();
      } else {
        // Fresh user:
        if (provider === 'github') {
          const ghUsername = displayName;
          state.gitHubAccounts = [
            {
              id: ghUsername.toLowerCase(),
              username: ghUsername,
              name: ghUsername,
              isActive: true,
              avatarUrl: avatarUrl || `https://github.com/${ghUsername}.png`
            }
          ];
        } else {
          // STRICT SECURITY: Non-GitHub signins (Google, Apple, Email) start with ZERO connected GitHub accounts!
          state.gitHubAccounts = [];
        }
        state.gitHubDiscoveredRepos = [];
        state.folders = [ ...INITIAL_SEED_FOLDERS ];
        state.projects = [ ...INITIAL_SEED_PROJECTS ];
        state.tasks = [ ...INITIAL_SEED_TASKS ];
        state.deletedTaskIds = [];
        state.deletedRepoIds = [];
        state.deletedFolderIds = [];
      }

      state.settings.autoSync = true;
      state.activeView = 'app';
      saveLocalState();
      renderAuthActiveState();
      hapticFeedback();
      syncWithCloud();
    }

    async function connectGitHubAccountToCurrentUser({ username, name, avatarUrl, email, token }) {
      const clean = (username || '').trim().replace(/^@/, '');
      if (!clean) {
        showToast('Could not resolve GitHub username.');
        return;
      }

      let resolvedName = (name || '').trim();
      let resolvedAvatar = (avatarUrl || '').trim();
      try {
        const headers = { 'Accept': 'application/vnd.github+json' };
        if (token) headers['Authorization'] = `Bearer ${token}`;
        const endpoint = token ? 'https://api.github.com/user' : `https://api.github.com/users/${encodeURIComponent(clean)}`;
        const res = await fetch(endpoint, { headers });
        if (res.ok) {
          const ghData = await res.json();
          if (ghData) {
            if (!resolvedName && ghData.name) resolvedName = ghData.name;
            if (!resolvedAvatar && ghData.avatar_url) resolvedAvatar = ghData.avatar_url;
          }
        }
      } catch (e) {}

      state.gitHubAccounts = state.gitHubAccounts || [];
      const existing = state.gitHubAccounts.find((a) => (a.id || '').toLowerCase() === clean.toLowerCase());
      if (existing) {
        if (resolvedName) existing.name = resolvedName;
        if (resolvedAvatar) existing.avatarUrl = resolvedAvatar;
        if (email) existing.email = email;
        if (token) existing.token = token;
        state.gitHubAccounts.forEach((a) => {
          a.isActive = (a.id || '').toLowerCase() === clean.toLowerCase();
        });
        showToast(`GitHub account @${clean} updated and activated!`);
      } else {
        state.gitHubAccounts.forEach((a) => { a.isActive = false; });
        state.gitHubAccounts.push({
          id: clean.toLowerCase(),
          username: clean,
          name: resolvedName || clean,
          email: email || '',
          isActive: true,
          avatarUrl: resolvedAvatar || `https://github.com/${clean}.png`,
          token: token || ''
        });
        showToast(`GitHub account @${clean} connected!`);
      }

      state.accountActiveTab = 'github';
      saveLocalState();
      renderSidebar();
      renderDetailPane();
      hapticFeedback();
      triggerAutoSync();
      fetchGitHubReposForUser(clean, true);
      syncAllLinkedGitHubIssues({ showToast: false, force: true });
    }

    async function resolveGitHubUserFromOAuthData(data) {
      let ghUsername = (data.username || '').trim().replace(/^@/, '');
      let ghName = data.name || '';
      let ghAvatar = data.avatarUrl || '';
      let ghEmail = data.email || '';
      const token = data.token || '';

      if (token && (!ghUsername || !ghAvatar)) {
        try {
          const res = await fetch('https://api.github.com/user', {
            headers: {
              'Accept': 'application/vnd.github+json',
              'Authorization': `Bearer ${token}`
            }
          });
          if (res.ok) {
            const profile = await res.json();
            ghUsername = ghUsername || profile.login || '';
            ghName = ghName || profile.name || ghUsername;
            ghAvatar = ghAvatar || profile.avatar_url || '';
            ghEmail = ghEmail || profile.email || '';
          }
        } catch (e) {}
      }

      return {
        username: ghUsername,
        name: ghName || ghUsername,
        avatarUrl: ghAvatar || (ghUsername ? `https://github.com/${ghUsername}.png` : ''),
        email: ghEmail,
        token: token
      };
    }

    let isLocalOAuthExchangeAvailable = false;
    fetch('./api/github/oauth/status', { cache: 'no-store' })
      .then((res) => (res.ok ? res.json() : null))
      .then((data) => {
        if (data && data.available) {
          isLocalOAuthExchangeAvailable = true;
        }
      })
      .catch(() => {});

    async function handleOAuthResult(data) {
      const provider = data.provider || 'service';
      const pendingMode = localStorage.getItem('proglist_oauth_pending_mode') || '';
      localStorage.removeItem('proglist_oauth_pending_mode');
      const mode = data.mode || pendingMode || 'signin';

      // When connecting/linking a GitHub account while already signed in (e.g. via Google)
      if (provider === 'github' && (mode === 'link' || isAuthenticated())) {
        const resolved = await resolveGitHubUserFromOAuthData(data);
        if (!resolved.username) {
          showToast('GitHub connection cancelled.');
          return;
        }
        await connectGitHubAccountToCurrentUser(resolved);
        return;
      }

      let email = data.email || '';
      let name = data.name || '';
      let avatarUrl = data.avatarUrl || '';
      if (provider === 'github') {
        const resolved = await resolveGitHubUserFromOAuthData(data);
        if (!resolved.username) {
          showToast('GitHub Sign In cancelled.');
          return;
        }
        name = resolved.username;
        avatarUrl = resolved.avatarUrl;
        email = resolved.email || `${resolved.username}@users.noreply.github.com`;
        initUserStateForEmail(email, resolved.name || resolved.username, avatarUrl, 'github', data.firebaseIdToken || '');
        if (resolved.token && state.gitHubAccounts && state.gitHubAccounts[0]) {
          state.gitHubAccounts[0].token = resolved.token;
          state.gitHubAccounts[0].name = resolved.name || resolved.username;
          saveLocalState();
        }
        showToast(`Signed in with GitHub as @${resolved.username}!`);
        setTimeout(() => switchView('app'), 150);
        return;
      }

      email = email || `${name || 'user'}@${provider}.com`;
      name = name || email.split('@')[0];
      initUserStateForEmail(email, name, avatarUrl, provider, data.firebaseIdToken || '');
      showToast(`Signed in with ${provider.charAt(0).toUpperCase() + provider.slice(1)} as ${email}!`);
      setTimeout(() => switchView('app'), 150);
    }

    function startOfficialGitHubOAuthFlow(mode = 'link') {
      const authInstance = (mode === 'link') ? getFirebaseGitHubLinkAuthInstance() : getFirebaseAuthInstance();
      localStorage.setItem('proglist_oauth_pending_mode', mode);

      if (isLocalOAuthExchangeAvailable) {
        const callbackUrl = getOAuthCallbackUrl();
        const ghAuthUrl = `https://github.com/login/oauth/authorize?client_id=YOUR_GITHUB_OAUTH_CLIENT_ID&scope=repo,read:user,user:email&redirect_uri=${encodeURIComponent(callbackUrl)}&state=${encodeURIComponent(mode)}&prompt=select_account`;
        showToast('Opening official GitHub Sign In...');
        openOAuthPopup(ghAuthUrl, 'GitHub OAuth', 540, 680);
        return;
      }

      if (authInstance && typeof window.firebase?.auth?.GithubAuthProvider === 'function') {
        const provider = new window.firebase.auth.GithubAuthProvider();
        provider.addScope('read:user');
        provider.addScope('user:email');
        provider.addScope('repo');
        provider.setCustomParameters({ allow_signup: 'true', prompt: 'select_account' });

        showToast('Opening official GitHub Sign In...');
        authInstance.signInWithPopup(provider)
          .then(async (result) => {
            const u = result && result.user;
            if (!u) return;
            let idToken = '';
            if (mode !== 'link') {
              try { idToken = await u.getIdToken(); } catch (err) {}
            }
            const addl = result.additionalUserInfo || {};
            const profile = addl.profile || {};
            const cred = result.credential || {};
            const ghUsername = addl.username || profile.login || '';
            const ghName = profile.name || u.displayName || ghUsername;
            const ghEmail = u.email || profile.email || '';
            const ghAvatar = u.photoURL || profile.avatar_url || (ghUsername ? `https://github.com/${ghUsername}.png` : '');

            handleOAuthResult({
              mode: mode,
              provider: 'github',
              username: ghUsername,
              email: ghEmail,
              name: ghName,
              avatarUrl: ghAvatar,
              token: cred.accessToken || '',
              firebaseIdToken: idToken
            });
          })
          .catch(async (err) => {
            console.warn('[ProgList GitHub Auth] Popup error:', err);
            const credFromErr = err && (err.credential || (typeof window.firebase?.auth?.GithubAuthProvider?.credentialFromError === 'function' ? window.firebase.auth.GithubAuthProvider.credentialFromError(err) : null));
            if (err && err.code === 'auth/account-exists-with-different-credential') {
              if (credFromErr && credFromErr.accessToken) {
                await handleOAuthResult({
                  mode: mode,
                  provider: 'github',
                  username: '',
                  email: err.email || '',
                  name: '',
                  avatarUrl: '',
                  token: credFromErr.accessToken
                });
                return;
              }
              const primaryAuth = getFirebaseAuthInstance();
              if (mode === 'link' && credFromErr && primaryAuth && primaryAuth.currentUser) {
                try {
                  const linkRes = await primaryAuth.currentUser.linkWithCredential(credFromErr);
                  const addl = (linkRes && linkRes.additionalUserInfo) || {};
                  const profile = addl.profile || {};
                  const cred = (linkRes && linkRes.credential) || credFromErr || {};
                  const ghUsername = addl.username || profile.login || '';
                  await handleOAuthResult({
                    mode: 'link',
                    provider: 'github',
                    username: ghUsername,
                    email: (linkRes.user && linkRes.user.email) || profile.email || err.email || '',
                    name: profile.name || ghUsername,
                    avatarUrl: profile.avatar_url || (ghUsername ? `https://github.com/${ghUsername}.png` : ''),
                    token: cred.accessToken || ''
                  });
                  return;
                } catch (linkErr) {
                  console.warn('[ProgList GitHub Auth] linkWithCredential error:', linkErr);
                }
              }
              localStorage.removeItem('proglist_oauth_pending_mode');
              showToast('Enable "Create multiple accounts for each identity provider" in Firebase Auth Settings, or sign in with Google first.');
              return;
            }
            if (err && (err.code === 'auth/popup-blocked' || err.code === 'auth/operation-not-supported-in-this-environment')) {
              showToast('Redirecting to official GitHub Sign In...');
              authInstance.signInWithRedirect(provider).catch((redirErr) => {
                localStorage.removeItem('proglist_oauth_pending_mode');
                showToast(`GitHub Sign-In error: ${redirErr?.message || 'Blocked'}`);
              });
            } else if (err && (err.code === 'auth/operation-not-allowed' || err.code === 'auth/configuration-not-found' || err.code === 'auth/unauthorized-domain')) {
              const callbackUrl = getOAuthCallbackUrl();
              const ghAuthUrl = `https://github.com/login/oauth/authorize?client_id=YOUR_GITHUB_OAUTH_CLIENT_ID&scope=repo,read:user,user:email&redirect_uri=${encodeURIComponent(callbackUrl)}&state=${encodeURIComponent(mode)}&prompt=select_account`;
              openOAuthPopup(ghAuthUrl, 'GitHub OAuth', 540, 680);
            } else if (err && err.code !== 'auth/popup-closed-by-user' && err.code !== 'auth/cancelled-popup-request') {
              localStorage.removeItem('proglist_oauth_pending_mode');
              showToast(`GitHub Sign-In error: ${err.message || err.code}`);
            } else {
              localStorage.removeItem('proglist_oauth_pending_mode');
            }
          });
        return;
      }

      const callbackUrl = getOAuthCallbackUrl();
      const ghAuthUrl = `https://github.com/login/oauth/authorize?client_id=YOUR_GITHUB_OAUTH_CLIENT_ID&scope=repo,read:user,user:email&redirect_uri=${encodeURIComponent(callbackUrl)}&state=${encodeURIComponent(mode)}&prompt=select_account`;
      showToast('Opening official GitHub Sign In...');
      openOAuthPopup(ghAuthUrl, 'GitHub OAuth', 540, 680);
    }
    window.__startOfficialGitHubOAuth = startOfficialGitHubOAuthFlow;

    // Listen for popup messages from oauth-callback.html
    window.addEventListener('message', (event) => {
      if (!event.data || typeof event.data !== 'object') return;
      if (event.data.type === 'PROGLIST_AUTH_SUCCESS') {
        handleOAuthResult(event.data);
      } else if (event.data.type === 'PROGLIST_AUTH_ERROR') {
        showToast(`Auth error: ${event.data.error || 'Failed'}`);
      }
    });

    // Check for pending OAuth payload or error (from full redirect flow)
    const pendingError = localStorage.getItem('proglist_oauth_pending_error');
    if (pendingError) {
      localStorage.removeItem('proglist_oauth_pending_error');
      showToast(`Auth error: ${pendingError}`);
    }
    const pendingPayload = localStorage.getItem('proglist_oauth_pending_payload');
    if (pendingPayload) {
      localStorage.removeItem('proglist_oauth_pending_payload');
      try {
        const parsed = JSON.parse(pendingPayload);
        if (parsed && parsed.type === 'PROGLIST_AUTH_SUCCESS') {
          handleOAuthResult(parsed);
        }
      } catch (e) {}
    }

    // Process Firebase Auth redirect result if returning from signInWithRedirect
    const fbAuthOnBoot = getFirebaseAuthInstance();
    if (fbAuthOnBoot) {
      fbAuthOnBoot.getRedirectResult().then(async (result) => {
        if (result && result.user) {
          const u = result.user;
          let idToken = '';
          try { idToken = await u.getIdToken(); } catch (e) {}
          const addl = result.additionalUserInfo || {};
          const isGitHub = (result.credential?.providerId === 'github.com') || (addl.providerId === 'github.com');
          if (isGitHub) {
            const profile = addl.profile || {};
            const ghUsername = addl.username || profile.login || '';
            handleOAuthResult({
              mode: 'signin',
              provider: 'github',
              username: ghUsername,
              email: u.email || profile.email || '',
              name: profile.name || u.displayName || ghUsername,
              avatarUrl: u.photoURL || profile.avatar_url || '',
              token: result.credential?.accessToken || '',
              firebaseIdToken: idToken
            });
          } else {
            handleOAuthResult({
              provider: 'google',
              email: u.email || '',
              name: u.displayName || (u.email ? u.email.split('@')[0] : 'User'),
              avatarUrl: u.photoURL || '',
              firebaseIdToken: idToken
            });
          }
        }
      }).catch((err) => {
        if (err && err.code && err.code !== 'auth/null-user') {
          console.warn('[ProgList Firebase Auth] Redirect result error:', err);
        }
      });
    }

    const fbGitHubLinkOnBoot = getFirebaseGitHubLinkAuthInstance();
    if (fbGitHubLinkOnBoot) {
      fbGitHubLinkOnBoot.getRedirectResult().then(async (result) => {
        if (result && result.user) {
          const u = result.user;
          const addl = result.additionalUserInfo || {};
          const profile = addl.profile || {};
          const cred = result.credential || {};
          const ghUsername = addl.username || profile.login || '';
          handleOAuthResult({
            mode: 'link',
            provider: 'github',
            username: ghUsername,
            email: u.email || profile.email || '',
            name: profile.name || u.displayName || ghUsername,
            avatarUrl: u.photoURL || profile.avatar_url || '',
            token: cred.accessToken || ''
          });
        }
      }).catch((err) => {
        if (err && err.code && err.code !== 'auth/null-user') {
          console.warn('[ProgList GitHub Link Auth] Redirect result error:', err);
        }
      });
    }

    // Provider Buttons: Open Official OAuth Screens
    document.getElementById('btn-auth-github')?.addEventListener('click', (e) => {
      e.preventDefault();
      hapticFeedback();
      startOfficialGitHubOAuthFlow('signin');
    });

    document.getElementById('btn-auth-google')?.addEventListener('click', (e) => {
      e.preventDefault();
      hapticFeedback();
      const authInstance = getFirebaseAuthInstance();
      if (authInstance && typeof window.firebase?.auth?.GoogleAuthProvider === 'function') {
        const provider = new window.firebase.auth.GoogleAuthProvider();
        const identityInput = document.getElementById('auth-identity-input');
        const enteredEmail = identityInput && identityInput.value.includes('@') ? identityInput.value.trim() : '';
        if (enteredEmail) {
          provider.setCustomParameters({ prompt: 'select_account', login_hint: enteredEmail });
        } else {
          provider.setCustomParameters({ prompt: 'select_account' });
        }
        showToast('Opening official Google Sign In...');
        // Trigger popup synchronously inside the user gesture (identical to Tutorio signInWithPopup)
        authInstance.signInWithPopup(provider)
          .then(async (result) => {
            const u = result && result.user;
            if (!u) return;
            let idToken = '';
            try { idToken = await u.getIdToken(); } catch (err) {}
            handleOAuthResult({
              provider: 'google',
              email: u.email || '',
              name: u.displayName || (u.email ? u.email.split('@')[0] : 'User'),
              avatarUrl: u.photoURL || '',
              firebaseIdToken: idToken
            });
          })
          .catch((err) => {
            console.warn('[ProgList Firebase Auth] Popup sign-in error:', err);
            if (err && (err.code === 'auth/popup-blocked' || err.code === 'auth/operation-not-supported-in-this-environment')) {
              showToast('Opening Google Sign In redirect...');
              authInstance.signInWithRedirect(provider).catch((redirErr) => {
                showToast(`Google Sign-In error: ${redirErr?.message || 'Blocked'}`);
              });
            } else if (err && err.code !== 'auth/popup-closed-by-user' && err.code !== 'auth/cancelled-popup-request') {
              showToast(`Google Sign-In error: ${err.message || err.code}`);
            }
          });
        return;
      }

      const callbackUrl = getOAuthCallbackUrl();
      const identityInput = document.getElementById('auth-identity-input');
      const enteredEmail = identityInput && identityInput.value.includes('@') ? identityInput.value.trim() : '';
      let googleAuthUrl = `https://accounts.google.com/o/oauth2/v2/auth?client_id=YOUR_GOOGLE_OAUTH_CLIENT_ID.apps.googleusercontent.com&redirect_uri=${encodeURIComponent(callbackUrl)}&response_type=token&scope=openid%20email%20profile&prompt=select_account`;
      if (enteredEmail) {
        googleAuthUrl += `&login_hint=${encodeURIComponent(enteredEmail)}`;
      }
      showToast('Opening official Google Account Chooser...');
      openOAuthPopup(googleAuthUrl, 'Google Sign In', 520, 640);
    });

    document.getElementById('btn-auth-apple')?.addEventListener('click', (e) => {
      e.preventDefault();
      hapticFeedback();
      const callbackUrl = getOAuthCallbackUrl();
      const appleAuthUrl = `https://appleid.apple.com/auth/authorize?client_id=com.proglist.app&redirect_uri=${encodeURIComponent(callbackUrl)}&response_type=code%20id_token&scope=name%20email&response_mode=form_post`;
      showToast('Opening official Apple ID Sign In...');
      openOAuthPopup(appleAuthUrl, 'Apple Sign In', 520, 640);
    });

    // Mobile touch physics & spring rebound gestures
    initMobileTouchPhysics();
  }

  // --- Mobile Touch Physics Engine (Apple Rubber-Band Spring Rebound & Edge Navigation) ---
  function initMobileTouchPhysics() {
    const detailBody = document.getElementById('detail-content-body');
    const sidebar = document.getElementById('pwa-sidebar');

    let touchStartY = 0;
    let touchStartX = 0;
    let isPullingSpring = false;
    let isHorizontalGesture = false;

    if (detailBody) {
      detailBody.addEventListener('touchstart', (e) => {
        if (e.touches.length !== 1) return;
        touchStartY = e.touches[0].clientY;
        touchStartX = e.touches[0].clientX;
        isPullingSpring = false;
        isHorizontalGesture = false;
      }, { passive: true });

      detailBody.addEventListener('touchmove', (e) => {
        if (e.touches.length !== 1) return;
        const currentY = e.touches[0].clientY;
        const currentX = e.touches[0].clientX;
        const deltaY = currentY - touchStartY;
        const deltaX = currentX - touchStartX;

        // Determine if horizontal edge swipe
        if (!isPullingSpring && Math.abs(deltaX) > Math.abs(deltaY) * 1.5 && Math.abs(deltaX) > 10) {
          isHorizontalGesture = true;
          return;
        }

        if (isHorizontalGesture) return;

        const scrollTop = detailBody.scrollTop;
        const maxScroll = Math.max(0, detailBody.scrollHeight - detailBody.clientHeight);

        // Top boundary: pulling down past top
        if (scrollTop <= 0 && deltaY > 0) {
          isPullingSpring = true;
          const damp = Math.pow(deltaY, 0.72) * 0.85;
          detailBody.style.transition = 'none';
          detailBody.style.transform = `translate3d(0, ${damp}px, 0)`;
        }
        // Bottom boundary: pulling up past bottom
        else if (scrollTop >= maxScroll && deltaY < 0) {
          isPullingSpring = true;
          const damp = -Math.pow(Math.abs(deltaY), 0.72) * 0.85;
          detailBody.style.transition = 'none';
          detailBody.style.transform = `translate3d(0, ${damp}px, 0)`;
        } else if (isPullingSpring) {
          detailBody.style.transform = 'translate3d(0, 0, 0)';
          isPullingSpring = false;
        }
      }, { passive: true });

      const releaseSpring = (e) => {
        if (isPullingSpring) {
          isPullingSpring = false;
          // Authentic Apple spring rebound curve with gentle physical overshoot
          detailBody.style.transition = 'transform 0.44s cubic-bezier(0.175, 0.885, 0.32, 1.275)';
          detailBody.style.transform = 'translate3d(0, 0, 0)';
          setTimeout(() => {
            detailBody.style.transition = '';
            detailBody.style.transform = '';
          }, 450);
        }

        // Left edge swipe to open sidebar (touch started within 48px from left edge, swiped right > 50px)
        if (e && e.changedTouches && e.changedTouches.length > 0) {
          const endX = e.changedTouches[0].clientX;
          const endY = e.changedTouches[0].clientY;
          const diffX = endX - touchStartX;
          const diffY = endY - touchStartY;
          if (touchStartX <= 48 && diffX > 50 && Math.abs(diffX) > Math.abs(diffY) * 1.3) {
            state.mobileNavLevel = 'sidebar';
            updateLayoutResponsiveness();
          }
        }
      };

      detailBody.addEventListener('touchend', releaseSpring, { passive: true });
      detailBody.addEventListener('touchcancel', releaseSpring, { passive: true });
    }

    // Sidebar swipe left to close
    if (sidebar) {
      let sidebarStartX = 0;
      let sidebarStartY = 0;
      sidebar.addEventListener('touchstart', (e) => {
        if (e.touches.length !== 1) return;
        sidebarStartX = e.touches[0].clientX;
        sidebarStartY = e.touches[0].clientY;
      }, { passive: true });

      sidebar.addEventListener('touchend', (e) => {
        if (e.changedTouches.length !== 1) return;
        const diffX = e.changedTouches[0].clientX - sidebarStartX;
        const diffY = e.changedTouches[0].clientY - sidebarStartY;
        if (diffX < -50 && Math.abs(diffX) > Math.abs(diffY) * 1.3) {
          state.mobileNavLevel = 'detail';
          updateLayoutResponsiveness();
        }
      }, { passive: true });
    }
  }

  // --- Device Viewport Preview Controller (Mobile 390px vs Desktop Simulator) ---
  function initDevicePreviewController() {
    const btnMobile = document.getElementById('btn-device-mobile');
    const btnDesktop = document.getElementById('btn-device-desktop');
    if (!btnMobile || !btnDesktop) return;

    // On real mobile devices or screens <= 768px, the simulator frame is never active
    const isMobileDevice = () => window.innerWidth <= 768 || /iPhone|iPad|iPod|Android/i.test(navigator.userAgent);

    if (isMobileDevice()) {
      document.body.classList.remove('device-mobile-preview');
      localStorage.removeItem('proglist_preview_device');
      state.mobileNavLevel = state.mobileNavLevel || 'detail';
      updateLayoutResponsiveness();
      return;
    }

    // On desktop, default to desktop layout unless explicitly set to mobile preview
    const savedMode = localStorage.getItem('proglist_preview_device') || 'desktop';

    function setDeviceMode(mode) {
      if (isMobileDevice()) {
        document.body.classList.remove('device-mobile-preview');
        return;
      }
      if (mode === 'mobile') {
        document.body.classList.add('device-mobile-preview');
        btnMobile.classList.add('active');
        btnDesktop.classList.remove('active');
        localStorage.setItem('proglist_preview_device', 'mobile');
        state.mobileNavLevel = 'detail';
        updateLayoutResponsiveness();
      } else {
        document.body.classList.remove('device-mobile-preview');
        btnDesktop.classList.add('active');
        btnMobile.classList.remove('active');
        localStorage.setItem('proglist_preview_device', 'desktop');
        updateLayoutResponsiveness();
      }
    }

    setDeviceMode(savedMode);

    btnMobile.addEventListener('click', () => setDeviceMode('mobile'));
    btnDesktop.addEventListener('click', () => setDeviceMode('desktop'));

    window.addEventListener('resize', () => {
      if (isMobileDevice()) {
        document.body.classList.remove('device-mobile-preview');
      }
      updateLayoutResponsiveness();
    });
  }

  // --- iOS Safari Standalone Haze Clearer (Forces Compositor Reflow) ---
  function clearIoSHaze() {
    const isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
    if (!isIOS) return;
    const fixer = document.createElement('div');
    fixer.setAttribute('aria-hidden', 'true');
    fixer.style.cssText = 'position:fixed;top:0;left:0;right:0;width:100%;height:1px;background:transparent;z-index:999999;pointer-events:none;transform:translateZ(0);';
    document.body.appendChild(fixer);
    requestAnimationFrame(() => {
      setTimeout(() => {
        fixer.remove();
      }, 300);
    });
  }

  // --- Live GitHub Star Count Badge (Only shown once meaningful count exists) ---
  function initGitHubStarsBadge() {
    fetch('https://api.github.com/repos/trialuvu/ProgList')
      .then((res) => {
        if (!res.ok) throw new Error('GitHub API response not ok');
        return res.json();
      })
      .then((repo) => {
        if (repo && typeof repo.stargazers_count === 'number') {
          const count = repo.stargazers_count;
          if (count >= 10) {
            document.querySelectorAll('#auth-star-count-text').forEach((el) => {
              el.textContent = `${count} GitHub stars`;
            });
          }
          if (count >= 1) {
            const screen1Stars = document.getElementById('screen1-github-stars');
            if (screen1Stars) {
              screen1Stars.textContent = `(${count} ★)`;
              screen1Stars.style.display = 'inline';
            }
            const showcaseBadge = document.getElementById('showcase-star-badge');
            const showcaseEl = document.getElementById('showcase-star-count-text');
            if (showcaseEl) {
              showcaseEl.textContent = `${count} GitHub ${count === 1 ? 'star' : 'stars'}`;
            }
            if (showcaseBadge) {
              showcaseBadge.style.display = 'inline-flex';
            }
          }
        }
      })
      .catch(() => {
        // Keep positive "Open source" badge intact when offline or repo stats are unavailable
      });
  }

  // --- Main Bootstrap ---
  function init() {
    try { clearIoSHaze(); } catch (e) { console.warn('[ProgList] clearIoSHaze failed:', e); }
    try { loadLocalState(); } catch (e) { console.warn('[ProgList] loadLocalState failed:', e); }
    try { registerServiceWorker(); } catch (e) { console.warn('[ProgList] registerServiceWorker failed:', e); }
    try { initEventListeners(); } catch (e) { console.warn('[ProgList] initEventListeners failed:', e); }
    try { initCustomPickers(); } catch (e) { console.warn('[ProgList] initCustomPickers failed:', e); }
    try { setupKeyboardShortcuts(); } catch (e) { console.warn('[ProgList] setupKeyboardShortcuts failed:', e); }
    try { setupPWAInstall(); } catch (e) { console.warn('[ProgList] setupPWAInstall failed:', e); }
    try { initDevicePreviewController(); } catch (e) { console.warn('[ProgList] initDevicePreviewController failed:', e); }
    try { initGitHubStarsBadge(); } catch (e) { console.warn('[ProgList] initGitHubStarsBadge failed:', e); }

    try { renderAuthActiveState(); } catch (e) { console.warn('[ProgList] renderAuthActiveState failed:', e); }
    try { renderApp(); } catch (e) { console.error('[ProgList] renderApp failed:', e); }

    try {
      if (!isAuthenticated() && !localStorage.getItem(STORAGE_KEYS.ACTIVE_VIEW)) {
        state.activeView = 'signin';
      } else {
        state.activeView = state.activeView || (isAuthenticated() ? 'app' : 'signin');
      }
      switchView(state.activeView);
    } catch (e) {
      console.error('[ProgList] switchView failed:', e);
      const appSection = document.getElementById('pwa-app-section');
      if (appSection) {
        appSection.style.setProperty('display', 'flex', 'important');
        appSection.classList.remove('hidden');
      }
    }

    // Expose Linear Git Workflow helpers globally
    try {
      window.getGitBranchCommand = getGitBranchCommand;
      window.copyGitBranch = copyGitBranch;
      window.scanGitHubForAutoClose = scanGitHubForAutoClose;
      window.processGitHubAutoCloseEvidence = processGitHubAutoCloseEvidence;
      window.getProjectPrefix = getProjectPrefix;
      window.slugifyForBranch = slugifyForBranch;
      window.ensureTaskIdentifiers = ensureTaskIdentifiers;
      window.isAuthenticated = isAuthenticated;
      window.__proglistState = state;
    } catch (e) {}

    // Automatic GitHub Issue Sync & Repo Metadata Hydration on boot whenever a GitHub account is linked
    try {
      if (hasConnectedGitHubAccount()) {
        setTimeout(() => {
          try { syncAllLinkedGitHubIssues({ showToast: false, force: true }); } catch (e) {}
          try { ensureGitHubRepoCreationDates(); } catch (e) {}
        }, 450);
      }
    } catch (e) {}

    // Silent background sync on startup only if authenticated
    try {
      if (isAuthenticated() && state.settings?.autoSync) {
        setTimeout(() => {
          try { syncWithCloud(); } catch (e) {}
        }, 1000);
      }
    } catch (e) {}
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
