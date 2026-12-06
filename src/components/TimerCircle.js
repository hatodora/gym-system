'use client';

export default function TimerCircle({ remaining, total, size = 220, color }) {
  const m = Math.floor(remaining / 60);
  const s = remaining % 60;
  const timeStr = `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
  const offset = total > 0 ? 880 * (1 - remaining / total) : 0;
  const strokeColor = color || '#a4ff00';

  return (
    <div style={{ position: 'relative', width: size, height: size }}>
      <svg className="timer-svg" viewBox="0 0 300 300" style={{ width: '100%', height: '100%' }}>
        <circle className="timer-circle-bg" cx="150" cy="150" r="140" />
        <circle
          className="timer-circle-fg"
          cx="150"
          cy="150"
          r="140"
          style={{ strokeDashoffset: offset, stroke: strokeColor }}
        />
      </svg>
      <div style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
      }}>
        <div className="anim-count-pulse" style={{
          fontSize: size > 200 ? 56 : 48,
          fontFamily: 'monospace',
          fontWeight: 900,
          color: '#fff',
          letterSpacing: '-2px',
        }}>
          {timeStr}
        </div>
        <div style={{ color: '#555', fontWeight: 700, fontSize: 14, marginTop: 4 }}>秒</div>
      </div>
    </div>
  );
}
