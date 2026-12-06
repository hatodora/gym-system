'use client';
import { useState, useEffect } from 'react';
import { ReactSortable } from 'react-sortablejs';

const TAB_KEYS = [
  { key: 'upper', label: '上半身 A' },
  { key: 'lower', label: '下半身 B' },
  { key: 'hiit', label: 'HIIT' },
  { key: 'recovery', label: 'リカバリー' },
];

export default function MasterSettingsModal({
  isOpen,
  onClose,
  presets,
  configSets,
  onSave,
}) {
  const [activeKey, setActiveKey] = useState('upper');
  const [tempData, setTempData] = useState([]);
  const [defaultSets, setDefaultSets] = useState(3);

  useEffect(() => {
    if (isOpen) {
      setActiveKey('upper');
      setTempData(
        JSON.parse(JSON.stringify(presets.upper || [])).map((item, i) => ({
          ...item,
          id: Date.now() + i,
        }))
      );
      setDefaultSets(configSets.upper || 3);
    }
  }, [isOpen, presets, configSets]);

  const switchTab = (key) => {
    setActiveKey(key);
    setTempData(
      JSON.parse(JSON.stringify(presets[key] || [])).map((item, i) => ({
        ...item,
        id: Date.now() + i,
      }))
    );
    setDefaultSets(configSets[key] || 3);
  };

  const updateItem = (index, field, value) => {
    setTempData((prev) => {
      const newData = [...prev];
      if (field === 'goal' || field === 'rest') value = parseInt(value) || 0;
      newData[index] = { ...newData[index], [field]: value };
      return newData;
    });
  };

  const removeItem = (index) => {
    setTempData((prev) => prev.filter((_, i) => i !== index));
  };

  const addItem = () => {
    setTempData((prev) => [
      ...prev,
      { id: Date.now(), name: '新規種目', type: 'reps', goal: 10, rest: 30, tips: '' },
    ]);
  };

  const handleSave = () => {
    const cleanData = tempData.map(({ id, ...rest }) => rest);
    onSave(activeKey, cleanData, defaultSets);
  };

  if (!isOpen) return null;

  return (
    <div className="anim-fade-in" style={{
      position: 'fixed',
      inset: 0,
      background: 'rgba(0,0,0,0.96)',
      zIndex: 50,
      display: 'flex',
      flexDirection: 'column',
      padding: '16px',
      paddingTop: 'max(16px, env(safe-area-inset-top))',
      paddingBottom: 'max(16px, env(safe-area-inset-bottom))',
      backdropFilter: 'blur(8px)',
    }}>
      {/* Header */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16, flexShrink: 0 }}>
        <h2 style={{ fontSize: 18, fontWeight: 800, color: '#fff' }}>マスター設定</h2>
        <button onClick={onClose} className="btn btn-secondary" style={{ fontSize: 13, padding: '8px 16px' }}>
          キャンセル
        </button>
      </div>

      {/* Tabs */}
      <div style={{ display: 'flex', gap: 6, marginBottom: 12, flexShrink: 0, overflowX: 'auto', paddingBottom: 4 }}>
        {TAB_KEYS.map(({ key, label }) => (
          <button
            key={key}
            onClick={() => switchTab(key)}
            className={`tab-btn ${activeKey === key ? 'active' : ''}`}
          >
            {label}
          </button>
        ))}
      </div>

      {/* Default Sets */}
      <div style={{
        marginBottom: 12,
        padding: '10px 14px',
        borderRadius: 12,
        background: '#2c2c2e',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        flexShrink: 0,
      }}>
        <span style={{ fontSize: 13, fontWeight: 700, color: '#888' }}>基本セット数</span>
        <select
          value={defaultSets}
          onChange={(e) => setDefaultSets(parseInt(e.target.value))}
          style={{ width: 80, textAlign: 'center', fontWeight: 700 }}
        >
          {[1, 2, 3, 4, 5].map((n) => (
            <option key={n} value={n}>{n}</option>
          ))}
        </select>
      </div>

      {/* Editor List */}
      <div className="scroll-area" style={{
        flex: 1,
        marginBottom: 12,
        borderRadius: 16,
        padding: 8,
        background: '#1c1c1e',
      }}>
        <ReactSortable
          list={tempData}
          setList={setTempData}
          animation={150}
          handle=".drag-handle"
          tag="ul"
          style={{ display: 'flex', flexDirection: 'column', gap: 12, listStyle: 'none' }}
        >
          {tempData.map((ex, index) => (
            <li
              key={ex.id}
              style={{
                padding: 14,
                borderRadius: 14,
                background: '#2c2c2e',
                border: '1px solid rgba(255,255,255,0.05)',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
                <div className="drag-handle">≡</div>
                <button onClick={() => removeItem(index)} className="btn btn-danger">削除</button>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, marginBottom: 8 }}>
                <div style={{ gridColumn: 'span 2' }}>
                  <label style={{ fontSize: 10, color: '#666', fontWeight: 600, marginBottom: 4, display: 'block' }}>種目名</label>
                  <input
                    type="text"
                    value={ex.name}
                    onChange={(e) => updateItem(index, 'name', e.target.value)}
                  />
                </div>
                <div>
                  <label style={{ fontSize: 10, color: '#666', fontWeight: 600, marginBottom: 4, display: 'block' }}>タイプ</label>
                  <select
                    value={ex.type}
                    onChange={(e) => updateItem(index, 'type', e.target.value)}
                  >
                    <option value="reps">回数</option>
                    <option value="time">時間</option>
                  </select>
                </div>
                <div>
                  <label style={{ fontSize: 10, color: '#666', fontWeight: 600, marginBottom: 4, display: 'block' }}>目標値</label>
                  <input
                    type="number"
                    value={ex.goal}
                    onChange={(e) => updateItem(index, 'goal', e.target.value)}
                    style={{ textAlign: 'center' }}
                  />
                </div>
                <div>
                  <label style={{ fontSize: 10, color: '#666', fontWeight: 600, marginBottom: 4, display: 'block' }}>休憩(秒)</label>
                  <input
                    type="number"
                    value={ex.rest || 0}
                    onChange={(e) => updateItem(index, 'rest', e.target.value)}
                    style={{ textAlign: 'center' }}
                  />
                </div>
              </div>

              <div>
                <label style={{ fontSize: 10, color: '#666', fontWeight: 600, marginBottom: 4, display: 'block' }}>コツ</label>
                <textarea
                  value={ex.tips || ''}
                  onChange={(e) => updateItem(index, 'tips', e.target.value)}
                  style={{ height: 56, resize: 'none' }}
                />
              </div>
            </li>
          ))}
        </ReactSortable>
        <button
          onClick={addItem}
          className="btn"
          style={{
            width: '100%',
            padding: '14px 0',
            marginTop: 12,
            border: '2px dashed #444',
            borderRadius: 14,
            color: '#666',
            background: 'transparent',
            fontSize: 14,
          }}
        >
          + 種目を追加
        </button>
      </div>

      {/* Save Button */}
      <button
        onClick={handleSave}
        className="btn btn-primary"
        style={{ width: '100%', fontSize: 18, flexShrink: 0 }}
      >
        保存して更新
      </button>
    </div>
  );
}
