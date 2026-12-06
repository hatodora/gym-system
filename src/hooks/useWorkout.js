'use client';
import { useState, useRef, useCallback } from 'react';

export function useWorkout() {
  const [exercises, setExercises] = useState([]);
  const [currentStepIndex, setCurrentStepIndex] = useState(0);
  const [workoutData, setWorkoutData] = useState([]);
  const [currentSet, setCurrentSet] = useState(1);
  const [totalSets, setTotalSets] = useState(3);
  const [screen, setScreen] = useState('setup'); // 'setup' | 'workout' | 'rest' | 'summary'

  // Timer states
  const [timerRemaining, setTimerRemaining] = useState(0);
  const [timerTotal, setTimerTotal] = useState(0);
  const [timerRunning, setTimerRunning] = useState(false);
  const timerIntervalRef = useRef(null);

  // Rest timer states
  const [restTimeRemaining, setRestTimeRemaining] = useState(0);
  const [restTimeTotal, setRestTimeTotal] = useState(0);
  const restTimerIntervalRef = useRef(null);

  // Audio
  const audioContextRef = useRef(null);

  // Refs for mutable state in intervals
  const exercisesRef = useRef(exercises);
  exercisesRef.current = exercises;
  const currentStepRef = useRef(currentStepIndex);
  currentStepRef.current = currentStepIndex;
  const currentSetRef = useRef(currentSet);
  currentSetRef.current = currentSet;
  const totalSetsRef = useRef(totalSets);
  totalSetsRef.current = totalSets;
  const workoutDataRef = useRef(workoutData);
  workoutDataRef.current = workoutData;

  const playCompleteSound = useCallback(() => {
    const ctx = audioContextRef.current;
    if (!ctx) return;
    if (ctx.state === 'suspended') ctx.resume();
    const o = ctx.createOscillator();
    const g = ctx.createGain();
    o.connect(g);
    g.connect(ctx.destination);
    o.type = 'triangle';
    o.frequency.setValueAtTime(523, ctx.currentTime);
    o.frequency.linearRampToValueAtTime(880, ctx.currentTime + 0.5);
    g.gain.setValueAtTime(0.3, ctx.currentTime);
    g.gain.exponentialRampToValueAtTime(0.01, ctx.currentTime + 1);
    o.start();
    o.stop(ctx.currentTime + 1);
  }, []);

  const stopTimer = useCallback(() => {
    if (timerIntervalRef.current) {
      clearInterval(timerIntervalRef.current);
      timerIntervalRef.current = null;
    }
    setTimerRunning(false);
  }, []);

  const startTimer = useCallback(() => {
    setTimerRunning(true);
    timerIntervalRef.current = setInterval(() => {
      setTimerRemaining((prev) => {
        if (prev <= 1) {
          clearInterval(timerIntervalRef.current);
          timerIntervalRef.current = null;
          setTimerRunning(false);
          playCompleteSound();
          return 0;
        }
        return prev - 1;
      });
    }, 1000);
  }, [playCompleteSound]);

  const toggleTimer = useCallback(() => {
    if (timerIntervalRef.current) {
      stopTimer();
    } else {
      startTimer();
    }
  }, [startTimer, stopTimer]);

  const moveToNext = useCallback(() => {
    const exs = exercisesRef.current;
    const step = currentStepRef.current;
    const curSet = currentSetRef.current;
    const totSets = totalSetsRef.current;

    const nextStep = step + 1;
    if (nextStep < exs.length) {
      setCurrentStepIndex(nextStep);
      // Setup the new step timer if needed
      const nextEx = exs[nextStep];
      if (nextEx.type === 'time') {
        setTimerTotal(nextEx.goal);
        setTimerRemaining(nextEx.goal);
      }
      setScreen('workout');
    } else if (curSet < totSets) {
      const newSet = curSet + 1;
      setCurrentSet(newSet);
      setCurrentStepIndex(0);
      // Setup first step timer
      const firstEx = exs[0];
      if (firstEx.type === 'time') {
        setTimerTotal(firstEx.goal);
        setTimerRemaining(firstEx.goal);
      }
      setScreen('workout');
    } else {
      setScreen('summary');
    }
  }, []);

  const startRestTimer = useCallback((seconds) => {
    setRestTimeTotal(seconds);
    setRestTimeRemaining(seconds);
    setScreen('rest');

    if (restTimerIntervalRef.current) clearInterval(restTimerIntervalRef.current);
    
    let remaining = seconds;
    restTimerIntervalRef.current = setInterval(() => {
      remaining--;
      setRestTimeRemaining(remaining);
      if (remaining <= 0) {
        clearInterval(restTimerIntervalRef.current);
        restTimerIntervalRef.current = null;
        playCompleteSound();
        // Auto skip rest
        setScreen('workout');
        // moveToNext inline
        const exs = exercisesRef.current;
        const step = currentStepRef.current;
        const curSet = currentSetRef.current;
        const totSets = totalSetsRef.current;
        const nextStep = step + 1;
        if (nextStep < exs.length) {
          setCurrentStepIndex(nextStep);
          const nextEx = exs[nextStep];
          if (nextEx.type === 'time') {
            setTimerTotal(nextEx.goal);
            setTimerRemaining(nextEx.goal);
          }
        } else if (curSet < totSets) {
          setCurrentSet(curSet + 1);
          setCurrentStepIndex(0);
          const firstEx = exs[0];
          if (firstEx.type === 'time') {
            setTimerTotal(firstEx.goal);
            setTimerRemaining(firstEx.goal);
          }
        } else {
          setScreen('summary');
        }
      }
    }, 1000);
  }, [playCompleteSound]);

  const skipRest = useCallback(() => {
    if (restTimerIntervalRef.current) {
      clearInterval(restTimerIntervalRef.current);
      restTimerIntervalRef.current = null;
    }
    moveToNext();
    setScreen('workout');
  }, [moveToNext]);

  const addRest = useCallback((sec) => {
    setRestTimeRemaining((prev) => {
      const newVal = prev + sec;
      setRestTimeTotal((total) => Math.max(total, newVal));
      return newVal;
    });
  }, []);

  const finishCurrentStep = useCallback(() => {
    stopTimer();
    const ex = exercisesRef.current[currentStepRef.current];
    const curSet = currentSetRef.current;
    const totSets = totalSetsRef.current;

    setWorkoutData((prev) => [
      ...prev,
      { name: ex.name, status: 'Done', actual: ex.goal, goal: ex.goal, set: curSet },
    ]);

    if (
      ex.rest > 0 &&
      !(currentStepRef.current === exercisesRef.current.length - 1 && curSet === totSets)
    ) {
      startRestTimer(ex.rest);
    } else {
      moveToNext();
    }
  }, [stopTimer, startRestTimer, moveToNext]);

  const startWorkout = useCallback((exerciseList, sets) => {
    if (exerciseList.length === 0) {
      alert('メニューが空です');
      return;
    }
    audioContextRef.current = new (window.AudioContext || window.webkitAudioContext)();
    setExercises(exerciseList);
    exercisesRef.current = exerciseList;
    setCurrentStepIndex(0);
    setWorkoutData([]);
    setTotalSets(sets);
    totalSetsRef.current = sets;
    setCurrentSet(1);
    currentSetRef.current = 1;

    // Setup first step
    const firstEx = exerciseList[0];
    if (firstEx.type === 'time') {
      setTimerTotal(firstEx.goal);
      setTimerRemaining(firstEx.goal);
    }
    setScreen('workout');
  }, []);

  const resetWorkout = useCallback(() => {
    setCurrentStepIndex(0);
    setWorkoutData([]);
    setCurrentSet(1);
    stopTimer();
    if (restTimerIntervalRef.current) {
      clearInterval(restTimerIntervalRef.current);
      restTimerIntervalRef.current = null;
    }
    setScreen('setup');
  }, [stopTimer]);

  const currentExercise = exercises[currentStepIndex] || null;
  const nextExerciseName =
    currentStepIndex < exercises.length - 1
      ? exercises[currentStepIndex + 1].name
      : currentSet < totalSets
      ? '次のセットへ'
      : '完了';
  const restNextName =
    currentStepIndex < exercises.length - 1
      ? exercises[currentStepIndex + 1].name
      : currentSet < totalSets
      ? exercises[0]?.name || '完了'
      : '完了';

  return {
    // State
    screen,
    exercises,
    currentStepIndex,
    currentExercise,
    nextExerciseName,
    restNextName,
    workoutData,
    currentSet,
    totalSets,
    timerRemaining,
    timerTotal,
    timerRunning,
    restTimeRemaining,
    restTimeTotal,
    // Actions
    startWorkout,
    finishCurrentStep,
    toggleTimer,
    stopTimer,
    skipRest,
    addRest,
    resetWorkout,
    setExercises,
    setScreen,
  };
}
