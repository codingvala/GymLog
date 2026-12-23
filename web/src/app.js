// Match WorkoutType.swift precisely (label + color + symbol). The color
// hex values mirror WorkoutType.color; the native app uses the same colors.
const WORKOUT_TYPES = [
    { id: 'chest', title: 'Chest', color: '#ff3333' },
    { id: 'shoulders', title: 'Shoulders', color: '#3399ff' },
    { id: 'biceps', title: 'Biceps', color: '#cc4dff' },
    { id: 'triceps', title: 'Triceps', color: '#00e6cc' },
    { id: 'back', title: 'Back', color: '#ffb300' },
    { id: 'legs', title: 'Legs', color: '#33e699' },
    { id: 'abs', title: 'Abs', color: '#ff4db8' },
    { id: 'cardio', title: 'Cardio', color: '#00ccff' }
];

const STORAGE_KEY = 'gymlog_records';
const OVERRIDES_KEY = 'gymlog_web_overrides';
const THEME_KEY = 'gymlog_theme';
const GITHUB_BACKUP_URL = 'https://api.github.com/repos/codingvala/gymlog-data/contents/workouts.json';
const WORKOUT_IDS = new Set(WORKOUT_TYPES.map(type => type.id));

const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const DAY_NAMES = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

let selectedDate = startOfDay(new Date());
let displayedWeekStart = getWeekStart(selectedDate);
let draftWorkouts = [];
let currentTheme = 'dark';
let toastTimer = null;
let githubRecords = null;
let githubLoadPending = true;

// ---------------------------------------------------------------- dates

function startOfDay(date) {
    const d = new Date(date);
    d.setHours(0, 0, 0, 0);
    return d;
}

function getWeekStart(date) {
    const d = new Date(date);
    const day = d.getDay(); // 0 = Sunday ... 6 = Saturday
    const diff = d.getDate() - day + (day === 0 ? -6 : 1);
    return startOfDay(new Date(d.setDate(diff)));
}

function addDays(date, days) {
    const d = new Date(date);
    d.setDate(d.getDate() + days);
    return startOfDay(d);
}

function addWeeks(date, weeks) {
    return addDays(date, weeks * 7);
}

function addMonths(date, months) {
    const d = new Date(date);
    d.setMonth(d.getMonth() + months);
    return startOfDay(d);
}

function isSameDay(a, b) {
    if (!a || !b) return false;
    return a.getFullYear() === b.getFullYear()
        && a.getMonth() === b.getMonth()
        && a.getDate() === b.getDate();
}

function isSameWeek(a, b) {
    return getWeekStart(a).getTime() === getWeekStart(b).getTime();
}

function dateKey(date) {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, '0');
    const d = String(date.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
}

function parseDateKey(key) {
    const [y, m, d] = key.split('-').map(Number);
    return startOfDay(new Date(y, m - 1, d));
}

function formatLongDay(date) {
    return new Intl.DateTimeFormat('en-US', { weekday: 'long', month: 'long', day: 'numeric' }).format(date);
}

function formatLongDate(date) {
    return new Intl.DateTimeFormat('en-US', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' }).format(date);
}

function formatMonthYear(date) {
    return new Intl.DateTimeFormat('en-US', { month: 'long', year: 'numeric' }).format(date);
}

function formatShortMonthDay(date) {
    return new Intl.DateTimeFormat('en-US', { month: 'short', day: 'numeric' }).format(date);
}

function formatNumericDay(date) {
    return new Intl.DateTimeFormat('en-US', { day: 'numeric' }).format(date);
}

function formatMonthYearOnly(date) {
    return new Intl.DateTimeFormat('en-US', { month: 'long', year: 'numeric' }).format(date);
}

function formatWeekRange(weekStart) {
    const first = new Date(weekStart);
    const last = addDays(weekStart, 6);
    const sameMonth = first.getMonth() === last.getMonth();
    const sameYear = first.getFullYear() === last.getFullYear();

    if (sameMonth && sameYear) {
        return `${formatNumericDay(first)}–${formatNumericDay(last)} ${formatMonthYear(first)}`;
    }
    return `${formatShortMonthDay(first)} – ${formatShortMonthDay(last)}`;
}

// ---------------------------------------------------------------- storage

function getRecords() {
    try {
        const localRecords = readStoredRecords(STORAGE_KEY, false);
        const overrides = readStoredRecords(OVERRIDES_KEY, true);
        const records = githubRecords === null ? { ...localRecords } : { ...githubRecords, ...localRecords };

        for (const [day, workouts] of Object.entries(overrides)) {
            if (workouts === null) {
                delete records[day];
            } else {
                records[day] = workouts;
            }
        }
        return records;
    } catch (e) {
        showErrorToast("Couldn't read saved workouts. Please try again.");
        return {};
    }
}

function readStoredRecords(key, allowTombstones) {
    const raw = localStorage.getItem(key);
    if (raw === null || raw.trim() === '') return {};

    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
        throw new Error('Stored workout data is invalid.');
    }

    const records = {};
    for (const [day, workouts] of Object.entries(parsed)) {
        if (!/^\d{4}-\d{2}-\d{2}$/.test(day) || dateKey(parseDateKey(day)) !== day) {
            throw new Error('Stored workout date is invalid.');
        }
        if (allowTombstones && workouts === null) {
            records[day] = null;
            continue;
        }
        if (!Array.isArray(workouts)
            || workouts.some(id => typeof id !== 'string' || !WORKOUT_IDS.has(id))) {
            throw new Error('Stored workout selection is invalid.');
        }
        records[day] = [...new Set(workouts)];
    }
    return records;
}

function saveRecords(records) {
    if (githubLoadPending) {
        return false;
    }
    try {
        if (githubRecords === null) {
            localStorage.setItem(STORAGE_KEY, JSON.stringify(records));
            return true;
        }

        const overrides = {};
        const days = new Set([...Object.keys(githubRecords), ...Object.keys(records)]);
        for (const day of days) {
            const hasRecord = Object.prototype.hasOwnProperty.call(records, day);
            const hasGitHubRecord = Object.prototype.hasOwnProperty.call(githubRecords, day);
            if (!hasRecord && hasGitHubRecord) {
                overrides[day] = null;
            } else if (hasRecord
                && (!hasGitHubRecord || !sameWorkoutSelection(records[day], githubRecords[day]))) {
                overrides[day] = records[day];
            }
        }
        localStorage.setItem(OVERRIDES_KEY, JSON.stringify(overrides));
        localStorage.removeItem(STORAGE_KEY);
        return true;
    } catch (e) {
        showErrorToast("Couldn't save workouts. Storage is unavailable.");
        return false;
    }
}

function sameWorkoutSelection(left, right) {
    return Array.isArray(left)
        && Array.isArray(right)
        && left.length === right.length
        && left.every((id, index) => id === right[index]);
}

async function loadGitHubRecords() {
    const statusEl = document.getElementById('data-source-status');
    statusEl.textContent = 'Loading workout data from GitHub…';
    try {
        const response = await fetch(GITHUB_BACKUP_URL, {
            headers: { Accept: 'application/vnd.github+json' },
            cache: 'no-store'
        });
        if (!response.ok) {
            throw new Error(`GitHub returned HTTP ${response.status}`);
        }

        const file = await response.json();
        if (file.encoding !== 'base64' || typeof file.content !== 'string') {
            throw new Error('GitHub returned an unsupported workout file.');
        }
        const bytes = Uint8Array.from(
            atob(file.content.replace(/\s/g, '')),
            character => character.charCodeAt(0)
        );
        const backup = JSON.parse(new TextDecoder().decode(bytes));
        if (!backup || !Array.isArray(backup.records)) {
            throw new Error('The GitHub workout file has an invalid format.');
        }

        const records = {};
        for (const record of backup.records) {
            if (!record || typeof record.date !== 'string' || !Array.isArray(record.workouts)) {
                throw new Error('The GitHub workout file contains an invalid record.');
            }
            const date = new Date(record.date);
            const dayKey = record.day === undefined ? dateKey(date) : record.day;
            if (Number.isNaN(date.getTime())
                || typeof dayKey !== 'string'
                || !/^\d{4}-\d{2}-\d{2}$/.test(dayKey)
                || record.workouts.some(id => typeof id !== 'string' || !WORKOUT_IDS.has(id))) {
                throw new Error('The GitHub workout file contains invalid workout data.');
            }
            if (dateKey(parseDateKey(dayKey)) !== dayKey) {
                throw new Error('The GitHub workout file contains an invalid date.');
            }
            records[dayKey] = [...new Set(record.workouts)];
        }

        githubRecords = records;
        githubLoadPending = false;
        statusEl.classList.remove('error');
        statusEl.textContent = 'GitHub workouts loaded. Website edits are saved only in this browser.';
        loadDraftForSelectedDate();
        renderWeekStrip();
        renderChecklist();
    } catch (error) {
        githubLoadPending = false;
        statusEl.classList.add('error');
        statusEl.textContent = `Couldn't load GitHub workouts (${error.message}). Showing this browser's local data.`;
        renderChecklist();
    }
}

// ---------------------------------------------------------------- state

function currentDraft() {
    const saved = getRecords()[dateKey(selectedDate)];
    return saved ? [...saved] : [];
}

function loadDraftForSelectedDate() {
    draftWorkouts = currentDraft();
}

function shiftWeekDisplay(byWeeks) {
    displayedWeekStart = addWeeks(displayedWeekStart, byWeeks);
    renderWeekStrip();
}

// ---------------------------------------------------------------- initialization

function initApp() {
    currentTheme = localStorage.getItem(THEME_KEY) || 'dark';
    document.documentElement.setAttribute('data-theme', currentTheme);
    updateThemeToggleIcon();

    renderWeekStrip();
    renderChecklist();
    setupEventListeners();
    loadGitHubRecords();
}

function setupEventListeners() {
    document.getElementById('submit-btn').addEventListener('click', submitWorkouts);
    document.getElementById('summary-btn').addEventListener('click', openWeeklySummaryModal);
    document.getElementById('clear-day-btn').addEventListener('click', clearSelectedDay);
    document.getElementById('clear-all-btn').addEventListener('click', clearAllData);
    document.getElementById('theme-toggle').addEventListener('click', toggleTheme);
    document.getElementById('week-prev').addEventListener('click', () => shiftWeekDisplay(-1));
    document.getElementById('week-next').addEventListener('click', () => shiftWeekDisplay(1));

    // Horizontal swipe on the week strip navigates weeks (mouse + touch).
    const stripEl = document.getElementById('week-strip');
    let startX = null;
    stripEl.addEventListener('pointerdown', (e) => {
        startX = e.clientX;
    });
    stripEl.addEventListener('pointerup', (e) => {
        if (startX === null) return;
        const diff = e.clientX - startX;
        startX = null;
        if (Math.abs(diff) > 40) {
            shiftWeekDisplay(diff > 0 ? -1 : 1);
        }
    });
}

// ---------------------------------------------------------------- rendering

function renderWeekStrip() {
    const weekTitleEl = document.getElementById('week-title');
    const weekRangeEl = document.getElementById('week-range');
    const stripEl = document.getElementById('week-strip');
    const records = getRecords();
    const today = startOfDay(new Date());

    weekTitleEl.textContent = isSameWeek(displayedWeekStart, today) ? 'This Week' : `Week of ${formatShortMonthDay(displayedWeekStart)}`;
    weekRangeEl.textContent = formatWeekRange(displayedWeekStart);

    stripEl.innerHTML = '';
    for (let i = 0; i < 7; i++) {
        const day = addDays(displayedWeekStart, i);
        const dayKey = dateKey(day);
        const saved = records[dayKey] || [];
        const isSelected = isSameDay(day, selectedDate);
        const isToday = isSameDay(day, today);

        const cell = document.createElement('button');
        cell.type = 'button';
        cell.className = 'day-cell'
            + (isSelected ? ' selected' : '')
            + (isToday && !isSelected ? ' today' : '');
        cell.setAttribute('aria-pressed', String(isSelected));

        // Dots show saved categories only.
        const maxDots = 3;
        let dotsHtml = '<div class="dots-container">';
        saved.slice(0, maxDots).forEach(id => {
            const type = WORKOUT_TYPES.find(t => t.id === id);
            if (type) dotsHtml += `<span class="dot" style="background-color: ${type.color};"></span>`;
        });
        if (saved.length > maxDots) dotsHtml += `<span class="overflow-indicator">+${saved.length - maxDots}</span>`;
        dotsHtml += '</div>';

        cell.innerHTML = `
            <span class="day-name">${DAYS[day.getDay()]}</span>
            <span class="day-num">${day.getDate()}</span>
            ${dotsHtml}
        `;

        const savedSummary = saved.length
            ? `, saved: ${saved.map(id => WORKOUT_TYPES.find(t => t.id === id)?.title).filter(Boolean).join(', ')}`
            : ', no workouts saved';
        cell.setAttribute('aria-label', `${formatLongDate(day)}${isToday ? ', today' : ''}${isSelected ? ', selected' : ''}${savedSummary}`);

        cell.addEventListener('click', () => {
            selectedDate = day;
            displayedWeekStart = getWeekStart(selectedDate);
            loadDraftForSelectedDate();
            renderWeekStrip();
            renderChecklist();
        });

        stripEl.appendChild(cell);
    }
}

function renderChecklist() {
    const titleEl = document.getElementById('selected-day-title');
    const subtitleEl = document.getElementById('selected-day-subtitle');
    const clearDayBtn = document.getElementById('clear-day-btn');
    const submitBtn = document.getElementById('submit-btn');
    const clearAllBtn = document.getElementById('clear-all-btn');
    const checklistEl = document.getElementById('checklist');
    const records = getRecords();
    const isReadOnly = githubLoadPending;

    titleEl.textContent = formatLongDay(selectedDate);

    const savedForDate = records[dateKey(selectedDate)];
    const hasSavedRecord = Array.isArray(savedForDate);

    const count = draftWorkouts.length;
    if (count === 0) {
        subtitleEl.textContent = 'No workouts ticked yet';
    } else {
        const names = draftWorkouts.map(id => WORKOUT_TYPES.find(t => t.id === id)?.title).filter(Boolean);
        subtitleEl.textContent = `${count} ${count === 1 ? 'workout' : 'workouts'}: ${names.join(', ')}`;
    }

    if (hasSavedRecord) {
        clearDayBtn.style.display = 'inline-flex';
        clearDayBtn.setAttribute('aria-label', `Clear workouts for ${formatLongDate(selectedDate)}`);
    } else {
        clearDayBtn.style.display = 'none';
    }

    submitBtn.querySelector('span').textContent = hasSavedRecord ? 'Update Workouts' : 'Submit Workouts';
    submitBtn.disabled = isReadOnly;
    clearDayBtn.disabled = isReadOnly;
    clearAllBtn.disabled = isReadOnly;

    checklistEl.innerHTML = '';
    WORKOUT_TYPES.forEach(type => {
        const isChecked = draftWorkouts.includes(type.id);

        const item = document.createElement('button');
        item.type = 'button';
        item.className = 'checklist-item' + (isChecked ? ' checked' : '');
        item.disabled = isReadOnly;
        item.style.setProperty('--item-color', type.color);
        item.setAttribute('aria-pressed', String(isChecked));
        item.setAttribute('aria-label', `${type.title}, ${isChecked ? 'selected' : 'not selected'}`);

        item.innerHTML = `
            <span class="item-info">
                <span class="item-color-indicator" style="background-color: ${type.color};"></span>
                <span class="item-title">${type.title}</span>
            </span>
            <span class="checkbox-custom"></span>
        `;

        item.addEventListener('click', () => {
            if (isChecked) {
                draftWorkouts = draftWorkouts.filter(id => id !== type.id);
            } else {
                draftWorkouts.push(type.id);
            }
            renderChecklist();
        });

        checklistEl.appendChild(item);
    });
}

function updateThemeToggleIcon() {
    document.getElementById('theme-toggle').textContent = currentTheme === 'dark' ? '☀️' : '🌙';
    document.getElementById('theme-toggle').setAttribute(
        'aria-label',
        currentTheme === 'dark' ? 'Switch to light theme' : 'Switch to dark theme'
    );
}

function toggleTheme() {
    currentTheme = currentTheme === 'dark' ? 'light' : 'dark';
    document.documentElement.setAttribute('data-theme', currentTheme);
    try {
        localStorage.setItem(THEME_KEY, currentTheme);
    } catch (e) { /* theme is non-critical */ }
    updateThemeToggleIcon();
}

// ---------------------------------------------------------------- actions

function submitWorkouts() {
    if (githubLoadPending) return;
    if (!saveRecords({ ...getRecords(), [dateKey(selectedDate)]: [...draftWorkouts] })) {
        return;
    }
    renderWeekStrip();
    renderChecklist();
    showToast(`${githubRecords === null ? 'Saved' : 'Saved in this browser'} for ${formatLongDay(selectedDate)}`);
}

function clearSelectedDay() {
    if (githubLoadPending) return;
    const records = getRecords();
    const dayKey = dateKey(selectedDate);
    if (!Object.prototype.hasOwnProperty.call(records, dayKey)) return;

    delete records[dayKey];
    if (!saveRecords(records)) return;

    loadDraftForSelectedDate();
    renderWeekStrip();
    renderChecklist();
    showToast("Cleared this day's workouts");
}

function clearAllData() {
    if (githubLoadPending) return;
    if (!window.confirm('Clear all workout data from this browser? This does not change GitHub or the iPhone app.')) return;
    try {
        if (githubRecords === null) {
            localStorage.removeItem(STORAGE_KEY);
            localStorage.removeItem(OVERRIDES_KEY);
        } else if (!saveRecords({})) {
            return;
        }
    } catch (e) {
        showErrorToast("Couldn't clear data.");
        return;
    }
    loadDraftForSelectedDate();
    renderWeekStrip();
    renderChecklist();
    showToast('All data cleared');
}

// ---------------------------------------------------------------- toast

function showToast(message, isError = false) {
    const toast = document.getElementById('toast');
    toast.textContent = (isError ? '⚠ ' : '✓ ') + message;
    toast.classList.add('show');
    if (toastTimer) clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toast.classList.remove('show'), isError ? 4000 : 2200);
}

function showErrorToast(message) {
    showToast(message, true);
}

// ---------------------------------------------------------------- weekly summary

function openWeeklySummaryModal() {
    const summarySelectedDate = new Date(selectedDate);
    let calendarMonthStart = new Date(summarySelectedDate.getFullYear(), summarySelectedDate.getMonth(), 1);

    const overlay = document.createElement('div');
    overlay.className = 'modal-overlay';
    overlay.setAttribute('role', 'dialog');
    overlay.setAttribute('aria-modal', 'true');

    function render() {
        const records = getRecords();
        const weekStart = getWeekStart(summarySelectedDate);
        const weekEnd = addDays(weekStart, 7);

        let trainingDays = 0;
        const counts = {};
        WORKOUT_TYPES.forEach(t => counts[t.id] = 0);
        let totalEntries = 0;

        Object.entries(records).forEach(([key, ids]) => {
            if (!Array.isArray(ids)) return;
            const day = parseDateKey(key);
            if (day < weekStart || day >= weekEnd || ids.length === 0) return;
            trainingDays += 1;
            ids.forEach(id => {
                if (counts.hasOwnProperty(id)) {
                    counts[id] += 1;
                    totalEntries += 1;
                }
            });
        });

        const maxCount = Math.max(1, ...Object.values(counts));
        const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

        // Build the 42-day grid starting on the Monday of the month's week.
        const firstOfMonth = new Date(calendarMonthStart.getFullYear(), calendarMonthStart.getMonth(), 1);
        const mondayOffset = (firstOfMonth.getDay() + 6) % 7; // Sunday -> 6
        const gridStart = addDays(firstOfMonth, -mondayOffset);

        let cellsHtml = '';
        for (let i = 0; i < 42; i++) {
            const day = addDays(gridStart, i);
            const inMonth = day.getMonth() === calendarMonthStart.getMonth();
            const isSelected = isSameDay(day, summarySelectedDate);
            const dayKey = dateKey(day);
            const saved = records[dayKey] || [];
            const hasSaved = Array.isArray(saved) && saved.length > 0;

            cellsHtml += `
                <button type="button" class="summary-day${inMonth ? '' : ' outside'}${isSelected ? ' selected' : ''}"
                    data-date="${dayKey}"
                    aria-label="${formatLongDate(day)}${inMonth ? '' : ' (previous/next month)'}${isSelected ? ', selected' : ''}${hasSaved ? ', saved workouts' : ', no workouts saved'}">
                    <span>${day.getDate()}</span>
                    <span class="summary-day-marker">${hasSaved ? '<span class="summary-day-dot"></span>' : '<span class="summary-day-marker-spacer"></span>'}</span>
                </button>
            `;
        }

        let totalsHtml;
        if (totalEntries === 0) {
            totalsHtml = '<div class="empty-state">No workouts logged in this week yet.</div>';
        } else {
            totalsHtml = '<div class="totals-list">';
            WORKOUT_TYPES.forEach(type => {
                const count = counts[type.id] || 0;
                if (count <= 0) return;
                const pct = Math.min(100, (count / maxCount) * 100);
                totalsHtml += `
                    <div class="totals-row">
                        <div class="totals-row-info">
                            <span class="totals-row-label">
                                <span class="totals-color-dot" style="background-color: ${type.color};"></span>
                                ${type.title}
                            </span>
                            <span class="totals-count">${count}</span>
                        </div>
                        <div class="totals-bar-bg">
                            <div class="totals-bar-fill" style="width: ${pct}%; background-color: ${type.color};"></div>
                        </div>
                    </div>`;
            });
            totalsHtml += '</div>';
        }

        overlay.innerHTML = `
            <div class="modal-content">
                <div class="modal-header">
                    <h2>Weekly Summary</h2>
                    <button type="button" class="close-btn" id="modal-close" aria-label="Close Weekly Summary">&times;</button>
                </div>

                <div class="summary-calendar-container">
                    <div class="summary-cal-nav">
                        <button type="button" id="prev-month" class="icon-btn small" aria-label="Previous month">‹</button>
                        <span class="summary-month-title">${formatMonthYear(calendarMonthStart)}</span>
                        <button type="button" id="next-month" class="icon-btn small" aria-label="Next month">›</button>
                    </div>
                    <div class="summary-cal-grid">
                        ${dayLabels.map(l => `<div class="summary-weekday">${l}</div>`).join('')}
                        ${cellsHtml}
                    </div>
                </div>

                <div class="weekly-totals-card">
                    <div class="totals-header">
                        <div>
                            <div class="totals-title">${formatWeekRange(weekStart)}</div>
                            <div class="totals-subtitle">${trainingDays} ${trainingDays === 1 ? 'day' : 'days'} trained</div>
                        </div>
                    </div>
                    ${totalsHtml}
                </div>
            </div>
        `;

        overlay.querySelector('#modal-close').addEventListener('click', closeModal);
        overlay.addEventListener('click', (e) => {
            if (e.target === overlay) closeModal();
        });
        overlay.querySelector('#prev-month').addEventListener('click', () => {
            calendarMonthStart = new Date(calendarMonthStart.getFullYear(), calendarMonthStart.getMonth() - 1, 1);
            render();
        });
        overlay.querySelector('#next-month').addEventListener('click', () => {
            calendarMonthStart = new Date(calendarMonthStart.getFullYear(), calendarMonthStart.getMonth() + 1, 1);
            render();
        });

        overlay.querySelectorAll('.summary-day').forEach(dayEl => {
            dayEl.addEventListener('click', () => {
                selectedDate = parseDateKey(dayEl.getAttribute('data-date'));
                displayedWeekStart = getWeekStart(selectedDate);
                loadDraftForSelectedDate();
                renderWeekStrip();
                renderChecklist();
                render(); // stay open; the calendar + totals follow the main selection
            });
        });

        overlay.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') closeModal();
        });
    }

    function closeModal() {
        document.removeEventListener('keydown', handleGlobalKeydown);
        if (overlay.parentNode) overlay.parentNode.removeChild(overlay);
    }

    function handleGlobalKeydown(e) {
        if (e.key === 'Escape') closeModal();
    }
    document.addEventListener('keydown', handleGlobalKeydown);

    render();
    document.body.appendChild(overlay);
}

window.addEventListener('DOMContentLoaded', initApp);
