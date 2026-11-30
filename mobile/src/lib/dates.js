const pad = (n) => String(n).padStart(2, '0');

// Today's date as YYYY-MM-DD in the phone's own time zone
export function localToday() {
  const d = new Date();
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

// 'YYYY-MM-DD' -> 'November 29, 2026'
// (built from the parts so the date doesn't shift with the time zone)
export function formatDate(dateString) {
  const [y, m, d] = dateString.slice(0, 10).split('-').map(Number);
  return new Date(y, m - 1, d).toLocaleDateString(undefined, {
    month: 'long', day: 'numeric', year: 'numeric',
  });
}
