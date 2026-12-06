'use client';
import { useState, useEffect } from 'react';
import { fetchHistory } from '@/lib/firebaseOps';

export default function HistoryModal({ isOpen, onClose }) {
  const [history, setHistory] = useState([]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (isOpen) {
      setLoading(true);
      fetchHistory()
        .then((h) => setHistory(h))
        .finally(() => setLoading(false));
    }
  }, [isOpen]);

  if (!isOpen) return null;

  return (
    <div className="anim-fade-in" style={{
      position: 'fixed',
      inset: 0,
      background: 'rgba(0,0,0,0.92)',
      zIndex: 50,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      padding: 20,
      backdropFilter: 'blur(8px)',
    }}>
      <div className="anim-slide-up" style={{
        width: '100%',
        maxWidth: 400,
        background: '#1c1c1e',
        borderRadius: 24,
        padding: 24,
        border: '1px solid rgba(255,255,255,0.06)',
        position: 'relative',
      }}>
        <button
          onClick={onClose}
          className="btn-icon"
          style={{
            position: 'absolute',
            top: 16,
            right: 16,
            width: 32,
            height: 32,
            fontSize: 16,
            color: '#888',
          }}
        >
          ×
        </button>
        <h2 style={{ fontSize: 18, fontWeight: 800, color: '#fff', marginBottom: 20 }}>活動ログ</h2>
        <div style={{ maxHeight: 300, overflowY: 'auto' }}>
          {loading ? (
            <p style={{ color: '#666', textAlign: 'center', padding: '32px 0' }}>読み込み中...</p>
          ) : history.length === 0 ? (
            <p style={{ color: '#666', textAlign: 'center', padding: '32px 0' }}>履歴がありません</p>
          ) : (
            <ul style={{ listStyle: 'none' }}>
              {history.slice(0, 20).map((h, i) => (
                <li key={i} style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  borderBottom: '1px solid rgba(255,255,255,0.05)',
                  padding: '12px 0',
                  fontSize: 14,
                  color: '#ccc',
                }}>
                  <span>{h.date}</span>
                  <span style={{ color: '#a4ff00', fontWeight: 700 }}>完了</span>
                </li>
              ))}
            </ul>
          )}
        </div>
      </div>
    </div>
  );
}
