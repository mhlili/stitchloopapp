import { Stack } from 'expo-router';

// Sell, warnings and stats slide in when opened from a tab (or history, etc.),
// but fade when swapping between each other with the header icons.
// AppHeader marks a swap with the param swap=1.
const overlay = ({ route }) => (
  route.params?.swap
    ? { animation: 'fade', animationDuration: 200 }
    : { animation: 'default' }
);

export default function RootLayout() {
  return (
    <Stack screenOptions={{ headerShown: false }}>
      <Stack.Screen name="sell" options={overlay} />
      <Stack.Screen name="warnings" options={overlay} />
      <Stack.Screen name="stats" options={overlay} />
    </Stack>
  );
}
