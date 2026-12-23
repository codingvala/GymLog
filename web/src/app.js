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

let selectedDate = new Date();
selectedDate.setHours(0,0,0,0);

let currentWeekOffset = 0; // 0 means current week

// Load records from localStorage
function getRecords() {
    try {
        const data = localStorage.getItem('gymlog_records');
        return data ? JSON.parse(data) : {};
    } catch (e) {
        return {};
    }
}

function saveRecords(records) {
    localStorage.setItem('gymlog_records', JSON.stringify(records));
}

function formatDateKey(date) {
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, '0');
    const d = String(date.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
}

// Get Monday of the week for a given date
function getStartOfWeek(date) {
    const d = new Date(date);
    const day = d.getDay();
    const diff = d.getDate() - day + (day === 0 ? -6 : 1); // adjust when day is sunday
    return new Date(d.setDate(diff));
}

function initApp() {
    renderWeekStrip();
    renderChecklist();
    setupEventListeners();
}

function renderWeekStrip() {
    const stripContainer = document.getElementById('week-strip');
    stripContainer.innerHTML = '';

    const startOfWeek = getStartOfWeek(selectedDate);
    // Adjust by week offset
    startOfWeek.setDate(startOfWeek.getDate() + (currentWeekOffset * 7));

    const records = getRecords();

    for (let i = 0; i < 7; i++) {
        const currDate = new Date(startOfWeek);
        currDate.setDate(startOfWeek.getDate() + i);

        const isSelected = formatDateKey(currDate) === formatDateKey(selectedDate);
        const dateKey = formatDateKey(currDate);
        const dayRecord = records[dateKey] || [];

        const dayCell = document.createElement('div');
        dayCell.className = `day-cell ${isSelected ? 'selected' : ''}`;

        const dayName = currDate.toLocaleDateString('en-US', { weekday: 'short' });
        const dayNum = currDate.getDate();

        let dotsHtml = '<div class="dots-container">';
        dayRecord.forEach(typeId => {
            const type = WORKOUT_TYPES.find(t => t.id === typeId);
            if (type) {
                dotsHtml += `<div class="dot" style="background-color: ${type.color};"></div>`;
            }
        });
        dotsHtml += '</div>';

        dayCell.innerHTML = `
            <span class="day-name">${dayName}</span>
            <span class="day-num">${dayNum}</span>
            ${dotsHtml}
        `;

        dayCell.addEventListener('click', () => {
            selectedDate = new Date(currDate);
            renderWeekStrip();
            renderChecklist();
        });

        stripContainer.appendChild(dayCell);
    }
}

function renderChecklist() {
    const checklistContainer = document.getElementById('checklist');
    checklistContainer.innerHTML = '';

    const records = getRecords();
    const dateKey = formatDateKey(selectedDate);
    const savedTypes = records[dateKey] || [];

    WORKOUT_TYPES.forEach(type => {
        const isChecked = savedTypes.includes(type.id);

        const item = document.createElement('div');
        item.className = `checklist-item ${isChecked ? 'checked' : ''}`;
        item.style.setProperty('--item-color', type.color);

        item.innerHTML = `
            <div class="item-info">
                <div class="item-color-indicator" style="background-color: ${type.color};"></div>
                <span class="item-title">${type.title}</span>
            </div>
            <div class="checkbox-custom"></div>
        `;

        item.addEventListener('click', () => {
            let currentRecords = getRecords();
            let dayList = currentRecords[dateKey] || [];

            if (dayList.includes(type.id)) {
                dayList = dayList.filter(id => id !== type.id);
            } else {
                dayList.push(type.id);
            }

            if (dayList.length > 0) {
                currentRecords[dateKey] = dayList;
            } else {
                delete currentRecords[dateKey];
            }

            saveRecords(currentRecords);
            renderChecklist();
            renderWeekStrip();
        });

        checklistContainer.appendChild(item);
    });
}

function setupEventListeners() {
    document.getElementById('submit-btn').addEventListener('click', () => {
        // Submit saves/confirms state and shows brief feedback
        const dateKey = formatDateKey(selectedDate);
        const records = getRecords();
        const count = (records[dateKey] || []).length;
        alert(`Workout saved for ${selectedDate.toDateString()} (${count} muscle groups logged)`);
        renderWeekStrip();
    });

    document.getElementById('summary-btn').addEventListener('click', () => {
        openSummaryModal();
    });

    document.getElementById('clear-btn').addEventListener('click', () => {
        if (confirm('Are you sure you want to clear all workout data? This cannot be undone.')) {
            localStorage.removeItem('gymlog_records');
            renderWeekStrip();
            renderChecklist();
            alert('All data cleared.');
        }
    });
}

function openSummaryModal() {
    const overlay = document.createElement('div');
    overlay.className = 'modal-overlay';

    const records = getRecords();

    let summaryHtml = '';
    // Generate summary for recent 30 days or all recorded dates
    const dates = Object.keys(records).sort().reverse();

    if (dates.length === 0) {
        summaryHtml = '<p style="text-align: center; color: rgba(255,255,255,0.7); padding: 20px;">No workouts logged yet.</p>';
    } else {
        dates.forEach(dateKey => {
            const types = records[dateKey];
            const dateObj = new Date(dateKey + 'T00:00:00');
            const formattedDate = dateObj.toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric', year: 'numeric' });

            let tagsHtml = '';
            types.forEach(typeId => {
                const type = WORKOUT_TYPES.find(t => t.id === typeId);
                if (type) {
                    tagsHtml += `<span class="tag" style="background-color: ${type.color};">${type.title}</span>`;
                }
            });

            summaryHtml += `
                <div class="summary-card">
                    <strong>${formattedDate}</strong>
                    <div class="summary-tags">${tagsHtml}</div>
                </div>
            `;
        });
    }

    overlay.innerHTML = `
        <div class="modal-content">
            <div class="modal-header">
                <h2>Weekly Summary</h2>
                <button class="close-btn">&times;</button>
            </div>
            <div class="summary-details">
                ${summaryHtml}
            </div>
        </div>
    `;

    overlay.querySelector('.close-btn').addEventListener('click', () => {
        document.body.removeChild(overlay);
    });

    overlay.addEventListener('click', (e) => {
        if (e.target === overlay) {
            document.body.removeChild(overlay);
        }
    });

    document.body.appendChild(overlay);
}

window.addEventListener('DOMContentLoaded', initApp);
