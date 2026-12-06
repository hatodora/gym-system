'use client';
import TimerCircle from './TimerCircle';

export default function RestScreen({
  restTimeRemaining,
  restTimeTotal,
  restNextName,
  onAddRest,
  onSkipRest,
}) {
  return (
    <div className="anim-fade-in" style={{
      flex: 1,
      display: 'flex',
      flexDirection: 'column',
      alignItems: 'center',
      justifyContent: 'center',
      padding: '24px 20px',
      paddingBottom: 'max(24px, env(safe-area-inset-bottom))',
      background: '#000',
      position: 'relative',
    }}>
      {/* Background glow */}
      <div className="rest-mode-bg" style={{
        position: 'absolute',
        inset: 0,
        pointerEvents: 'none',
      }} />

      <h2 className="anim-bounce-in text-glow-green" style={{
        fontSize: 36,
        fontWeight: 900,
        color: '#a4ff00',
        marginBottom: 8,
        position: 'relative',
      }}>
        休憩中
      </h2>
      <p style={{ color: '#888', fontWeight: 700, marginBottom: 28, fontSize: 14, position: 'relative' }}>
        次は: <span style={{ color: '#fff' }}>{restNextName}</span>
      </p>

      <div style={{ marginBottom: 32, position: 'relative' }}>
        <TimerCircle
          remaining={restTimeRemaining}
          total={restTimeTotal}
          size={220}
          color="#a4ff00"
        />
      </div>

      <div style={{
        display: 'flex',
        gap: 12,
        width: '100%',
        maxWidth: 360,
        position: 'relative',
      }}>
        <button
          onClick={() => onAddRest(10)}
          className="btn btn-secondary"
          style={{ flex: 1 }}
        >
          +10秒
        </button>
        <button
          onClick={onSkipRest}
          className="btn btn-primary"
          style={{ flex: 2, fontSize: 18 }}
        >
          スキップして開始
        </button>
      </div>
    </div>
  );
}
