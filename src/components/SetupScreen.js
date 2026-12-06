'use client';
import DaySelector from './DaySelector';
import WorkoutList from './WorkoutList';
import { SCHEDULE } from '@/data/constants';

function getTargetLabel(key) {
  if (key === 'upper') return '胸・肩・腕';
  if (key === 'lower') return '脚・臀部';
  if (key === 'hiit') return '心肺機能';
  return '回復・調整';
}

export default function SetupScreen({
  selectedDay,
  onSelectDay,
  exercises,
  onReorderExercises,
  setCount,
  onSetCountChange,
  onStartWorkout,
}) {
  const schedule = SCHEDULE[selectedDay];
  const dayLabels = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
  const today = new Date().getDay();
  const dayLabel = selectedDay === today ? 'TODAY' : dayLabels[selectedDay];

  let totalEst = 0;
  exercises.forEach((ex) => {
    totalEst += ex.type === 'time' ? ex.goal : ex.goal * 3;
  });
  const sets = setCount;
  const estimatedMin = Math.ceil(
    (totalEst * sets + sets * exercises.length * 60) / 60
  );

  return (
    <div style={{ flex: 1, display: 'flex', flexDirection: 'column', overflow: 'hidden' }}>
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', padding: '12px 16px', overflow: 'hidden' }}>
        <DaySelector selectedDay={selectedDay} onSelectDay={onSelectDay} />

        {/* Menu Info Panel */}
        <div
          className="anim-fade-in"
          style={{
            background: '#2c2c2e',
            borderLeft: `4px solid ${schedule.color}`,
            borderRadius: 14,
            padding: '14px 16px',
            marginBottom: 12,
            flexShrink: 0,
          }}
        >
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <div>
              <div style={{ fontSize: 10, color: '#888', fontWeight: 700, textTransform: 'uppercase', letterSpacing: 1 }}>
                {dayLabel}
              </div>
              <div style={{ fontSize: 20, fontWeight: 800, color: '#fff', marginTop: 2 }}>
                {schedule.label}
              </div>
            </div>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontSize: 10, color: '#888' }}>ターゲット</div>
              <div style={{ fontSize: 14, fontWeight: 700, color: '#a4ff00', marginTop: 2 }}>
                {getTargetLabel(schedule.key)}
              </div>
            </div>
          </div>
        </div>

        {/* Set Count + Start Button */}
        <div style={{ display: 'flex', gap: 10, marginBottom: 12, flexShrink: 0 }}>
          <div style={{
            flex: 1,
            background: '#1c1c1e',
            borderRadius: 14,
            padding: '10px 14px',
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'center',
          }}>
            <label style={{ fontSize: 10, color: '#888', fontWeight: 700, textTransform: 'uppercase', letterSpacing: 0.5, marginBottom: 4 }}>
              セット数
            </label>
            <select
              value={setCount}
              onChange={(e) => onSetCountChange(parseInt(e.target.value))}
              style={{ fontSize: 18, fontWeight: 700, padding: '6px 8px' }}
            >
              {[1, 2, 3, 4, 5].map((n) => (
                <option key={n} value={n}>{n} セット</option>
              ))}
            </select>
          </div>
          <button
            onClick={onStartWorkout}
            className="btn btn-primary anim-pulse-glow"
            style={{ flex: 2, fontSize: 20, fontWeight: 800 }}
          >
            スタート
          </button>
        </div>

        {/* Workout List Container */}
        <div style={{
          flex: 1,
          display: 'flex',
          flexDirection: 'column',
          minHeight: 0,
          background: '#1c1c1e',
          borderRadius: 18,
          border: '1px solid rgba(255,255,255,0.05)',
          overflow: 'hidden',
        }}>
          <div style={{
            padding: '12px 16px',
            borderBottom: '1px solid rgba(255,255,255,0.05)',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            flexShrink: 0,
          }}>
            <span style={{ fontSize: 12, fontWeight: 700, color: '#888' }}>本日のメニュー</span>
            <span style={{ fontSize: 11, color: '#555' }}>予想: 約{estimatedMin}分</span>
          </div>
          <div className="scroll-area" style={{ padding: 8 }}>
            <WorkoutList
              exercises={exercises}
              onReorder={onReorderExercises}
            />
          </div>
        </div>
      </div>
    </div>
  );
}
