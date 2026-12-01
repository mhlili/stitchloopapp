import { View, Pressable, StyleSheet } from 'react-native';
import { router, usePathname } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

// The two dashed loops from the mockup's logo
function Logo() {
  return (
    <View style={styles.logo} accessibilityLabel="Stitch Loop">
      <View style={styles.loop} />
      <View style={[styles.loop, styles.loopRight]} />
    </View>
  );
}

// Sell, warnings and stats are "one layer on top" screens: opening one never
// stacks on top of another, so Back always returns to where you started.
const OVERLAYS = ['/sell', '/warnings', '/stats'];

// Shared header: logo on the left, sell, warnings and stats buttons on the right.
// Pass showBack on screens opened on top of the tabs (stats, history, etc.).
export default function AppHeader({ showBack = false }) {
  const insets = useSafeAreaInsets();
  const pathname = usePathname();

  function open(path) {
    if (pathname === path) return;                    // already here: do nothing
    if (OVERLAYS.includes(pathname)) {
      // swap between overlays; swap=1 makes _layout.jsx fade instead of slide
      router.replace({ pathname: path, params: { swap: '1' } });
    } else {
      router.push(path);                              // slides in, one layer on top
    }
  }

  // The icon for the screen you're on is plum, so you can see where you are
  const iconColor = (path) => (pathname === path ? '#3b2335' : '#000');

  return (
    <View style={[styles.header, { paddingTop: insets.top + 8 }]}>
      <View style={styles.left}>
        {showBack && (
          <Pressable onPress={() => router.back()} hitSlop={12} accessibilityLabel="Go back">
            <Ionicons name="chevron-back" size={26} color="#000" />
          </Pressable>
        )}
        <Logo />
      </View>

      <View style={styles.right}>
        <Pressable onPress={() => open('/sell')} hitSlop={8} accessibilityLabel="Sell">
          <Ionicons name="pricetag" size={26} color={iconColor('/sell')} />
        </Pressable>
        <Pressable onPress={() => open('/warnings')} hitSlop={8} accessibilityLabel="Bottom of the closet">
          <Ionicons name="alert-circle" size={30} color={iconColor('/warnings')} />
        </Pressable>
        <Pressable onPress={() => open('/stats')} hitSlop={8} accessibilityLabel="Stats">
          <Ionicons name="stats-chart" size={26} color={iconColor('/stats')} />
        </Pressable>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 18,
    paddingBottom: 12,
    backgroundColor: '#fff',
  },
  left: { flexDirection: 'row', alignItems: 'center', gap: 6 },
  right: { flexDirection: 'row', alignItems: 'center', gap: 14 },
  logo: { flexDirection: 'row', alignItems: 'center' },
  loop: {
    width: 34,
    height: 26,
    borderRadius: 13,
    borderWidth: 2.5,
    borderStyle: 'dashed',
    borderColor: '#2b2340',
  },
  loopRight: { marginLeft: -6 },
});
