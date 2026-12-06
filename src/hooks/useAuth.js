'use client';
import { useState, useEffect, useCallback } from 'react';
import { auth, provider } from '@/lib/firebase';
import {
  onAuthStateChanged,
  signInWithRedirect,
  getRedirectResult,
  signOut,
} from 'firebase/auth';

export function useAuth() {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let isMounted = true;

    // Handle redirect result after returning from Google sign-in page
    getRedirectResult(auth)
      .then((result) => {
        if (result?.user && isMounted) {
          setUser(result.user);
        }
      })
      .catch((e) => {
        // Ignore errors here — onAuthStateChanged handles the actual state
        console.error('Redirect result error:', e.code, e.message);
      });

    const unsubscribe = onAuthStateChanged(auth, (firebaseUser) => {
      if (isMounted) {
        setUser(firebaseUser);
        setLoading(false);
      }
    });

    return () => {
      isMounted = false;
      unsubscribe();
    };
  }, []);

  const loginGoogle = useCallback(async () => {
    try {
      // Always use redirect — avoids all cross-origin popup/iframe issues
      await signInWithRedirect(auth, provider);
    } catch (e) {
      console.error('Login error:', e);
      alert('ログインに失敗しました: ' + e.message);
    }
  }, []);

  const logoutGoogle = useCallback(async () => {
    try {
      await signOut(auth);
    } catch (e) {
      alert(e.message);
    }
  }, []);

  return { user, loading, loginGoogle, logoutGoogle };
}
