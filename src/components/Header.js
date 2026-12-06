'use client';

export default function Header({ user, streakData, onLogin, onLogout, onOpenSettings, onOpenHistory }) {
  return (
    <header
      className="safe-top"
      style={{
        padding: '12px 16px',
        paddingTop: 'max(12px, env(safe-area-inset-top))',
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
        background: 'rgba(0,0,0,0.85)',
        backdropFilter: 'blur(16px)',
        WebkitBackdropFilter: 'blur(16px)',
        borderBottom: '1px solid rgba(255,255,255,0.06)',
        flexShrink: 0,
        zIndex: 10,
      }}
    >
      {/* Left: Logo + Status */}
      <div style={{ minWidth: 0 }}>
        <h1 style={{ fontSize: 20, fontWeight: 800, letterSpacing: '-0.5px', lineHeight: 1.2 }}>
          WORKOUT <span style={{ color: '#a4ff00' }}>MASTER</span>
        </h1>
        <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginTop: 2 }}>
          <div className={`cloud-dot ${user ? 'online' : ''}`} />
          <span style={{ fontSize: 11, color: '#888', fontWeight: 600 }}>
            {user ? user.displayName || 'User' : 'Guest'}
          </span>
          {streakData.count > 0 && (
            <div className="streak-badge">🔥 {streakData.count}</div>
          )}
        </div>
      </div>

      {/* Right: Actions */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexShrink: 0 }}>
        {!user ? (
          <button
            onClick={onLogin}
            className="btn"
            style={{
              background: '#fff',
              color: '#000',
              fontSize: 12,
              fontWeight: 700,
              padding: '8px 14px',
              borderRadius: 10,
            }}
          >
            ログイン
          </button>
        ) : (
          <button
            onClick={onLogout}
            className="btn"
            style={{
              background: 'transparent',
              color: '#aaa',
              fontSize: 12,
              fontWeight: 600,
              padding: '8px 12px',
              borderRadius: 10,
              border: '1px solid #444',
            }}
          >
            ログアウト
          </button>
        )}
        <button onClick={onOpenSettings} className="btn-icon">⚙️</button>
        <button
          onClick={onOpenHistory}
          className="btn-icon"
          style={{ boxShadow: '0 0 0 2px rgba(255,59,48,0.4)' }}
        >
          📊
        </button>
      </div>
    </header>
  );
}
