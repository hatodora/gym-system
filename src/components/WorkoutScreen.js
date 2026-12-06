'use client';
import TimerCircle from './TimerCircle';

export default function WorkoutScreen({
  currentExercise,
  nextExerciseName,
  currentSet,
  totalSets,
  timerRemaining,
  timerTotal,
  timerRunning,
  onToggleTimer,
  onFinishStep,
}) {
  if (!currentExercise) return null;

  const openVideoHelp = () => {
    window.open(
      `https://www.youtube.com/results?search_query=${encodeURIComponent(
        currentExercise.name + ' フォーム'
      )}`,
      '_blank'
    );
  };

  return (
    <div className="anim-fade-in" style={{
      flex: 1,
      display: 'flex',
      flexDirection: 'column',
      padding: '16px 20px',
      paddingBottom: 'max(16px, env(safe-area-inset-bottom))',
      background: '#000',
      overflow: 'hidden',
    }}>
      {/* Set Counter */}
      <div style={{ marginBottom: 8, flexShrink: 0 }}>
        <span style={{
          fontSize: 11,
          fontWeight: 700,
          color: '#666',
          textTransform: 'uppercase',
          letterSpacing: 2,
          border: '1px solid #333',
          padding: '6px 14px',
          borderRadius: 20,
          display: 'inline-block',
        }}>
          セット <span style={{ color: '#fff' }}>{currentSet}</span> / {totalSets}
        </span>
      </div>

      {/* Main Content */}
      <div style={{
        flex: 1,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        overflow: 'auto',
      }}>
        {/* Exercise Name + Help */}
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 6 }}>
          <h2 className="anim-bounce-in" style={{
            fontSize: 28,
            fontWeight: 900,
            color: '#fff',
            textAlign: 'center',
            lineHeight: 1.2,
          }}>
            {currentExercise.name}
          </h2>
          <button
            onClick={openVideoHelp}
            className="btn-icon"
            style={{ color: '#00e0ff', border: '1px solid #444', width: 38, height: 38, fontSize: 16 }}
          >
            ?
          </button>
        </div>

        {/* Next Exercise */}
        <div style={{ color: '#555', fontWeight: 700, fontSize: 13, marginBottom: 16, letterSpacing: 1 }}>
          次は: <span style={{ color: '#ccc' }}>{nextExerciseName}</span>
        </div>

        {/* Tips */}
        <div style={{
          width: '100%',
          maxWidth: 360,
          background: '#1c1c1e',
          borderLeft: '3px solid #ffdb00',
          borderRadius: 10,
          padding: '10px 14px',
          marginBottom: 20,
        }}>
          <p style={{ fontSize: 11, color: '#888', fontWeight: 700, marginBottom: 4 }}>💡 ポイント</p>
          <p style={{ fontSize: 13, color: '#ddd', lineHeight: 1.5 }}>
            {currentExercise.tips || 'フォームを意識して'}
          </p>
        </div>

        {/* Reps View */}
        {currentExercise.type === 'reps' && (
          <div className="anim-bounce-in" style={{ textAlign: 'center', marginBottom: 16 }}>
            <div className="text-glow-green" style={{
              fontSize: 120,
              fontWeight: 900,
              lineHeight: 1,
              color: '#a4ff00',
            }}>
              {currentExercise.goal}
            </div>
            <div style={{
              fontSize: 18,
              fontWeight: 700,
              color: '#555',
              letterSpacing: 8,
              marginTop: -4,
            }}>
              回
            </div>
          </div>
        )}

        {/* Time View */}
        {currentExercise.type === 'time' && (
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
            <div style={{ marginBottom: 16 }}>
              <TimerCircle remaining={timerRemaining} total={timerTotal} size={200} />
            </div>
            <button
              onClick={onToggleTimer}
              className="btn btn-primary"
              style={{ width: '100%', maxWidth: 280, fontSize: 20, padding: '16px 0' }}
            >
              {timerRunning ? '一時停止' : timerRemaining === timerTotal ? 'スタート' : '再開'}
            </button>
          </div>
        )}
      </div>

      {/* Finish Button */}
      <div style={{ flexShrink: 0, paddingTop: 12 }}>
        <button
          onClick={onFinishStep}
          className="btn btn-action"
          style={{ width: '100%', fontSize: 22, fontWeight: 800 }}
        >
          完了！次へ
        </button>
      </div>
    </div>
  );
}
