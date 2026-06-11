/**
 * Records user activity on every request so the power manager's idle timer
 * resets whenever the app talks to the backend.
 */
export const activityTracker = (powerManager) => (req, res, next) => {
  powerManager.recordUserActivity();
  next();
};
