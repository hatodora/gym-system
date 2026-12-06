'use client';

const DAY_LABELS = ['日', '月', '火', '水', '木', '金', '土'];

export default function DaySelector({ selectedDay, onSelectDay }) {
  const today = new Date().getDay();

  return (
    <div style={{
      display: 'grid',
      gridTemplateColumns: 'repeat(7, 1fr)',
      gap: 6,
      marginBottom: 12,
      flexShrink: 0,
    }}>
      {DAY_LABELS.map((label, idx) => (
        <button
          key={idx}
          onClick={() => onSelectDay(idx)}
          className={`day-btn ${idx === selectedDay ? 'active' : ''} ${idx === today ? 'today' : ''}`}
        >
          {label}
        </button>
      ))}
    </div>
  );
}
