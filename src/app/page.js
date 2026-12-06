'use client';
import { useState, useEffect, useCallback } from 'react';
import { useAuth } from '@/hooks/useAuth';
import { useWorkout } from '@/hooks/useWorkout';
import { SCHEDULE, DEFAULT_PRESETS, DEFAULT_SETS } from '@/data/constants';
import {
  loadUserPresets,
  saveUserPresets,
  loadStreak,
  updateStreak,
  saveToFirestore,
} from '@/lib/firebaseOps';

import Header from '@/components/Header';
import SetupScreen from '@/components/SetupScreen';
import WorkoutScreen from '@/components/WorkoutScreen';
import RestScreen from '@/components/RestScreen';
import SummaryScreen from '@/components/SummaryScreen';
import MasterSettingsModal from '@/components/MasterSettingsModal';
import HistoryModal from '@/components/HistoryModal';

export default function HomePage() {
  const { user, loading, loginGoogle, logoutGoogle } = useAuth();
  const workout = useWorkout();

  // App state
  const [presets, setPresets] = useState(JSON.parse(JSON.stringify(DEFAULT_PRESETS)));
  const [configSets, setConfigSets] = useState(JSON.parse(JSON.stringify(DEFAULT_SETS)));
  const [streakData, setStreakData] = useState({ count: 0, lastDate: null });
  const [selectedDay, setSelectedDay] = useState(new Date().getDay());
  const [setCount, setSetCount] = useState(3);
  const [exercises, setExercises] = useState([]);

  // Modals
  const [showSettings, setShowSettings] = useState(false);
  const [showHistory, setShowHistory] = useState(false);

  // Load exercises for a given schedule key
  const loadExercisesForKey = useCallback(
    (key, currentPresets, currentConfigSets) => {
      const items = (currentPresets[key] || []).map((item, i) => ({
        id: Date.now() + i,
        ...item,
      }));
      setExercises(items);
      setSetCount(currentConfigSets[key] || 3);
    },
    []
  );

  // Select day handler (exact logic from original selectDay)
  const handleSelectDay = useCallback(
    (dayIndex) => {
      setSelectedDay(dayIndex);
      const schedule = SCHEDULE[dayIndex];
      loadExercisesForKey(schedule.key, presets, configSets);
    },
    [presets, configSets, loadExercisesForKey]
  );

  // Initial data load when user logs in
  useEffect(() => {
    async function initData() {
      if (user) {
        const result = await loadUserPresets();
        if (result) {
          setPresets(result.presets);
          setConfigSets(result.sets);
          const todayIndex = new Date().getDay();
          setSelectedDay(todayIndex);
          const schedule = SCHEDULE[todayIndex];
          loadExercisesForKey(schedule.key, result.presets, result.sets);
        }
        const streak = await loadStreak();
        setStreakData(streak);
      } else {
        // Guest: load defaults
        const todayIndex = new Date().getDay();
        setSelectedDay(todayIndex);
        loadExercisesForKey(
          SCHEDULE[todayIndex].key,
          DEFAULT_PRESETS,
          DEFAULT_SETS
        );
      }
    }
    if (!loading) initData();
  }, [user, loading, loadExercisesForKey]);

  // Start workout
  const handleStartWorkout = useCallback(() => {
    workout.startWorkout(exercises, setCount);
  }, [exercises, setCount, workout]);

  // Save and reset after workout
  const handleSaveAndReset = useCallback(async () => {
    const today = new Date().toLocaleDateString('ja-JP');
    await saveToFirestore({
      date: today,
      timestamp: Date.now(),
      data: workout.workoutData,
    });
    const newStreak = await updateStreak(streakData);
    setStreakData(newStreak);
    workout.resetWorkout();
    // Reload today's schedule
    const todayIndex = new Date().getDay();
    setSelectedDay(todayIndex);
    loadExercisesForKey(SCHEDULE[todayIndex].key, presets, configSets);
  }, [workout, streakData, presets, configSets, loadExercisesForKey]);

  // Save master settings
  const handleSaveMasterSettings = useCallback(
    async (key, data, sets) => {
      const newPresets = { ...presets, [key]: data };
      const newConfigSets = { ...configSets, [key]: sets };
      setPresets(newPresets);
      setConfigSets(newConfigSets);
      await saveUserPresets(newPresets, newConfigSets);
      setShowSettings(false);
      // Reload today's exercises
      const todayIndex = new Date().getDay();
      setSelectedDay(todayIndex);
      loadExercisesForKey(SCHEDULE[todayIndex].key, newPresets, newConfigSets);
      alert('設定を保存しました！');
    },
    [presets, configSets, loadExercisesForKey]
  );

  // Reorder exercises from drag
  const handleReorderExercises = useCallback((newList) => {
    setExercises(newList);
  }, []);

  if (loading) {
    return (
      <div
        id="app-root"
        className="flex items-center justify-center"
      >
        <div className="text-2xl font-bold animate-pulse" style={{ color: 'var(--aw-green)' }}>
          WORKOUT MASTER
        </div>
      </div>
    );
  }

  return (
    <div id="app-root">
      {/* Setup Screen */}
      {workout.screen === 'setup' && (
        <>
          <Header
            user={user}
            streakData={streakData}
            onLogin={loginGoogle}
            onLogout={logoutGoogle}
            onOpenSettings={() => setShowSettings(true)}
            onOpenHistory={() => setShowHistory(true)}
          />
          <SetupScreen
            selectedDay={selectedDay}
            onSelectDay={handleSelectDay}
            exercises={exercises}
            onReorderExercises={handleReorderExercises}
            setCount={setCount}
            onSetCountChange={setSetCount}
            onStartWorkout={handleStartWorkout}
          />
        </>
      )}

      {/* Workout Screen */}
      {workout.screen === 'workout' && (
        <WorkoutScreen
          currentExercise={workout.currentExercise}
          nextExerciseName={workout.nextExerciseName}
          currentSet={workout.currentSet}
          totalSets={workout.totalSets}
          timerRemaining={workout.timerRemaining}
          timerTotal={workout.timerTotal}
          timerRunning={workout.timerRunning}
          onToggleTimer={workout.toggleTimer}
          onFinishStep={workout.finishCurrentStep}
        />
      )}

      {/* Rest Screen */}
      {workout.screen === 'rest' && (
        <RestScreen
          restTimeRemaining={workout.restTimeRemaining}
          restTimeTotal={workout.restTimeTotal}
          restNextName={workout.restNextName}
          onAddRest={workout.addRest}
          onSkipRest={workout.skipRest}
        />
      )}

      {/* Summary Screen */}
      {workout.screen === 'summary' && (
        <SummaryScreen
          workoutData={workout.workoutData}
          onSaveAndReset={handleSaveAndReset}
        />
      )}

      {/* Modals */}
      <MasterSettingsModal
        isOpen={showSettings}
        onClose={() => setShowSettings(false)}
        presets={presets}
        configSets={configSets}
        onSave={handleSaveMasterSettings}
      />
      <HistoryModal
        isOpen={showHistory}
        onClose={() => setShowHistory(false)}
      />
    </div>
  );
}
