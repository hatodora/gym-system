import { auth, db } from "./firebase";
import {
  collection,
  addDoc,
  query,
  where,
  orderBy,
  limit,
  getDocs,
  doc,
  setDoc,
  getDoc,
} from "firebase/firestore";
import { DEFAULT_PRESETS, DEFAULT_SETS } from "@/data/constants";

// --- FIREBASE OPS (exact logic from original) ---

export async function loadUserPresets() {
  if (!auth.currentUser) return null;
  try {
    const docSnap = await getDoc(
      doc(db, "users", auth.currentUser.uid, "config", "presets")
    );
    if (docSnap.exists()) {
      const data = docSnap.data();
      return {
        presets: data.presets || DEFAULT_PRESETS,
        sets: data.sets || DEFAULT_SETS,
      };
    } else {
      // Save defaults if no presets found
      await saveUserPresets(DEFAULT_PRESETS, DEFAULT_SETS);
      return { presets: DEFAULT_PRESETS, sets: DEFAULT_SETS };
    }
  } catch (e) {
    console.error("LoadPresets Error", e);
    return null;
  }
}

export async function saveUserPresets(presets, sets) {
  if (!auth.currentUser) return;
  await setDoc(
    doc(db, "users", auth.currentUser.uid, "config", "presets"),
    { presets, sets }
  );
}

export async function loadStreak() {
  if (!auth.currentUser) return { count: 0, lastDate: null };
  try {
    const docSnap = await getDoc(
      doc(db, "users", auth.currentUser.uid, "meta", "streak")
    );
    if (docSnap.exists()) return docSnap.data();
    return { count: 0, lastDate: null };
  } catch (e) {
    console.error("LoadStreak Error", e);
    return { count: 0, lastDate: null };
  }
}

export async function updateStreak(streakData) {
  if (!auth.currentUser) return streakData;
  const todayStr = new Date().toLocaleDateString("ja-JP");
  if (streakData.lastDate !== todayStr) {
    const newStreak = { count: streakData.count + 1, lastDate: todayStr };
    await setDoc(
      doc(db, "users", auth.currentUser.uid, "meta", "streak"),
      newStreak
    );
    return newStreak;
  }
  return streakData;
}

export async function saveToFirestore(entry) {
  if (!auth.currentUser) {
    alert("ログインしていないため保存されませんでした。");
    return;
  }
  try {
    await addDoc(
      collection(db, "users", auth.currentUser.uid, "history"),
      entry
    );
    alert("記録を保存しました！");
  } catch (e) {
    alert(
      "保存エラー: " + e.message + "\nFirebaseのルールを確認してください。"
    );
  }
}

export async function fetchHistory() {
  if (!auth.currentUser) return [];
  try {
    const q = query(
      collection(db, "users", auth.currentUser.uid, "history"),
      orderBy("timestamp", "desc"),
      limit(30)
    );
    const qs = await getDocs(q);
    const h = [];
    qs.forEach((d) => h.push(d.data()));
    return h;
  } catch (e) {
    console.error(e);
    return [];
  }
}
