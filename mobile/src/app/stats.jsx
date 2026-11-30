import { useCallback, useMemo, useState } from 'react';
import {
  View, Text, Pressable, Modal, FlatList, StyleSheet, Alert, ActivityIndicator, ScrollView,
} from 'react-native';
import { useFocusEffect } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import AppHeader from '../components/AppHeader';
import { api } from '../lib/api';

const pad = (n) => String(n).padStart(2, '0');

// The last 12 months as { value: '2026-11', label: 'November 2026' }, newest first
function recentMonths(count = 12) {
  const now = new Date();
  return Array.from({ length: count }, (_, i) => {
    const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
    return {
      value: `${d.getFullYear()}-${pad(d.getMonth() + 1)}`,
      label: d.toLocaleDateString(undefined, { month: 'long', year: 'numeric' }),
    };
  });
}

const money = (n) => `$${Number(n).toFixed(2)}`;

export default function Stats() {
  const insets = useSafeAreaInsets();
  const months = useMemo(() => recentMonths(), []);
  const [month, setMonth] = useState(months[0]);
  const [pickerOpen, setPickerOpen] = useState(false);
  const [stats, setStats] = useState(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async (m) => {
    setLoading(true);
    try {
      setStats(await api(`/users/me/stats?month=${m.value}`));
    } catch (err) {
      Alert.alert('Could not load your stats', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useFocusEffect(useCallback(() => { load(month); }, [load, month]));

  function chooseMonth(m) {
    setPickerOpen(false);
    setMonth(m);
  }

  return (
    <View style={styles.screen}>
      <AppHeader showBack />

      {!stats ? (
        <ActivityIndicator style={styles.loading} />
      ) : (
        <ScrollView contentContainerStyle={styles.content}>
          {/* Whole wardrobe, all time: the same whichever month is picked */}
          <View style={styles.stat}>
            <Text style={styles.big}>
              {stats.cost_per_wear == null ? 'No wears yet' : money(stats.cost_per_wear)}
            </Text>
            <Text style={styles.label}>average cost per wear</Text>
            <Text style={styles.detail}>
              {money(stats.total_spent)} spent / {stats.total_wears} {stats.total_wears === 1 ? 'wear' : 'wears'}, whole wardrobe
            </Text>
          </View>

          <View style={styles.divider} />

          <Pressable
            style={styles.monthButton}
            onPress={() => setPickerOpen(true)}
            accessibilityLabel={`Monthly stats for ${month.label}. Change month`}
          >
            <Text style={styles.monthTitle}>{month.label}</Text>
            <Ionicons name="caret-down" size={16} color="#000" />
          </Pressable>

          <View style={[styles.monthStats, loading && styles.dimmed]}>
            <View style={styles.stat}>
              <Text style={styles.big}>{stats.items_sold}</Text>
              <Text style={styles.label}>items sold</Text>
            </View>
            <View style={styles.stat}>
              <Text style={styles.big}>{stats.items_bought}</Text>
              <Text style={styles.label}>items bought</Text>
            </View>
          </View>
        </ScrollView>
      )}

      <Modal visible={pickerOpen} transparent animationType="slide" onRequestClose={() => setPickerOpen(false)}>
        <View style={styles.backdrop}>
          <Pressable style={styles.dismissArea} onPress={() => setPickerOpen(false)} accessibilityLabel="Close" />
          <View style={[styles.sheet, { paddingBottom: insets.bottom + 12 }]}>
            <Text style={styles.sheetTitle}>Choose a month</Text>
            <FlatList
              data={months}
              keyExtractor={(m) => m.value}
              renderItem={({ item }) => (
                <Pressable
                  style={styles.monthRow}
                  onPress={() => chooseMonth(item)}
                  accessibilityRole="button"
                  accessibilityState={{ selected: item.value === month.value }}
                >
                  <Text style={styles.monthRowText}>{item.label}</Text>
                  {item.value === month.value && <Ionicons name="checkmark" size={20} color="#000" />}
                </Pressable>
              )}
            />
          </View>
        </View>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  loading: { marginTop: 48 },
  content: { alignItems: 'center', paddingTop: 28, paddingBottom: 40, paddingHorizontal: 32 },
  stat: { alignItems: 'center', marginBottom: 28 },
  big: { fontSize: 48, fontWeight: '400', color: '#000' },
  label: { fontSize: 14, color: '#000', marginTop: 2 },
  detail: { fontSize: 12, color: '#555', marginTop: 6 },
  divider: { alignSelf: 'stretch', height: 1, backgroundColor: '#d0d0d0', marginBottom: 24 },
  monthButton: { flexDirection: 'row', alignItems: 'center', gap: 6, marginBottom: 24 },
  monthTitle: { fontSize: 18, fontWeight: '700' },
  monthStats: { alignItems: 'center' },
  dimmed: { opacity: 0.4 },
  backdrop: { flex: 1, backgroundColor: 'rgba(0,0,0,0.25)' },
  dismissArea: { flex: 1 },
  sheet: { maxHeight: '55%', backgroundColor: '#fff', paddingTop: 16 },
  sheetTitle: { fontSize: 17, fontWeight: '700', textAlign: 'center', marginBottom: 8 },
  monthRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: 14,
    paddingHorizontal: 24,
    borderTopWidth: 1,
    borderTopColor: '#eee',
  },
  monthRowText: { fontSize: 16 },
});