'use client';

export default function SummaryScreen({ workoutData, onSaveAndReset }) {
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
    }}>
      <h2 className="anim-bounce-in text-glow-green" style={{
        fontSize: 32,
        fontWeight: 900,
        color: '#a4ff00',
        marginBottom: 20,
        textAlign: 'center',
      }}>
        お疲れ様でした！
      </h2>

      <div style={{
        width: '100%',
        maxWidth: 400,
        background: '#1c1c1e',
        borderRadius: 18,
        border: '2px solid rgba(164, 255, 0, 0.3)',
        marginBottom: 24,
        maxHeight: '50vh',
        overflowY: 'auto',
      }}>
        <ul style={{ padding: '16px 20px' }}>
          {workoutData.map((d, i) => (
            <li
              key={i}
              className="anim-slide-up"
              style={{
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                borderBottom: '1px solid rgba(255,255,255,0.06)',
                padding: '12px 0',
                animationDelay: `${i * 40}ms`,
                listStyle: 'none',
              }}
            >
              <span style={{ fontSize: 14, color: '#ddd' }}>
                {d.name}{' '}
                <span style={{ fontSize: 11, color: '#666' }}>Set{d.set}</span>
              </span>
              <span style={{ fontFamily: 'monospace', fontWeight: 700, fontSize: 16, color: '#a4ff00' }}>
                {d.actual}
              </span>
            </li>
          ))}
        </ul>
      </div>

      <button
        onClick={onSaveAndReset}
        className="btn btn-secondary"
        style={{ fontSize: 18, padding: '16px 40px', borderRadius: 28 }}
      >
        保存してホームへ
      </button>
    </div>
  );
}
