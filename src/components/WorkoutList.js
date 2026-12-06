'use client';
import { ReactSortable } from 'react-sortablejs';

export default function WorkoutList({ exercises, onReorder }) {
  return (
    <ReactSortable
      list={exercises}
      setList={onReorder || (() => {})}
      animation={150}
      handle=".drag-handle"
      tag="ul"
      style={{ display: 'flex', flexDirection: 'column', gap: 8 }}
    >
      {exercises.map((ex, i) => (
        <li
          key={ex.id}
          className="exercise-item anim-slide-up"
          style={{ animationDelay: `${i * 40}ms` }}
        >
          <div className="drag-handle">≡</div>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontWeight: 700, fontSize: 15, color: '#fff', marginBottom: 2 }}>
              {ex.name}
            </div>
            <div style={{
              fontSize: 11,
              color: '#666',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
              whiteSpace: 'nowrap',
            }}>
              {ex.tips || ''}
            </div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexShrink: 0 }}>
            <span style={{
              fontSize: 10,
              fontWeight: 700,
              color: '#a4ff00',
              background: 'rgba(0,0,0,0.4)',
              padding: '3px 8px',
              borderRadius: 6,
              textTransform: 'uppercase',
            }}>
              {ex.type === 'reps' ? '回' : '秒'}
            </span>
            <span style={{ fontFamily: 'monospace', fontSize: 20, fontWeight: 800, color: '#fff' }}>
              {ex.goal}
            </span>
          </div>
        </li>
      ))}
    </ReactSortable>
  );
}
