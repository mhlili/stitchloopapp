import { useCallback, useState } from 'react';
import {
  View, Text, Image, FlatList, Pressable, StyleSheet, Alert, RefreshControl,
} from 'react-native';
import { useFocusEffect, router } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { api } from '../../lib/api';

// The Wardrobe tab: a 2-column grid of the logged-in user's items.
// Data comes from GET /items, which reads the item_wear_stats view
// (wear count and cost per wear are calculated there, never stored).

const PLUM = '#3b2335';

const money = (n) => `$${Number(n).toFixed(2)}`;

// "$68.00/1 = $68.00", the same format as the Bottom of the Closet tiles
function costLine(item) {
  if (item.purchase_price == null) return item.wear_count ? null : 'never worn';
  if (!item.wear_count) return `${money(item.purchase_price)}, never worn`;
  return `${money(item.purchase_price)}/${item.wear_count} = ${money(item.cost_per_wear)}`;
}

export default function Wardrobe() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      setItems(await api('/items'));
    } catch (err) {
      Alert.alert('Could not load your wardrobe', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  // Reload every time this tab comes into view, so new or bought items show up
  useFocusEffect(useCallback(() => { load(); }, [load]));

  function renderItem({ item }) {
    const cost = costLine(item);
    return (
      <Pressable
        style={styles.card}
        onPress={() => router.push(`/item/${item.item_id}`)}   // opens item/[id].jsx
        accessibilityLabel={item.item_name}
      >
        {item.image_url
          ? <Image source={{ uri: item.image_url }} style={styles.square} resizeMode="contain" />
          : <View style={[styles.square, styles.noImage]} />}

        {/* is_listed comes back as 1 or 0 from the EXISTS in the query */}
        {item.is_listed ? (
          <View style={styles.badge}>
            <Text style={styles.badgeText}>LISTED</Text>
          </View>
        ) : null}

        <Text style={styles.name} numberOfLines={1}>{item.item_name}</Text>
        {cost && <Text style={styles.meta}>{cost}</Text>}
      </Pressable>
    );
  }

  return (
    <View style={styles.screen}>
      <FlatList
        contentContainerStyle={styles.content}
        data={items}
        numColumns={2}
        keyExtractor={(item) => String(item.item_id)}
        refreshControl={<RefreshControl refreshing={loading} onRefresh={load} />}
        ListEmptyComponent={
          !loading && <Text style={styles.empty}>Your wardrobe is empty. Tap Add item to add your first piece.</Text>
        }
        // The "Add item" bar sits above the grid and scrolls with it
        ListHeaderComponent={
          <Pressable
            style={styles.addBar}
            onPress={() => router.push('/add-item')}   // opens add-item.jsx
            accessibilityRole="button"
          >
            <Ionicons name="add" size={22} color={PLUM} />
            <Text style={styles.addText}>Add item</Text>
          </Pressable>
        }
        renderItem={renderItem}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  content: { padding: 10 },
  addBar: {
    flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 6,
    margin: 6, paddingVertical: 16,
    backgroundColor: '#fff', borderWidth: 2, borderColor: PLUM, borderStyle: 'dashed',
  },
  addText: { fontSize: 16, fontWeight: '700', color: PLUM },
  card: {
    flex: 1, margin: 6, maxWidth: '50%',
    backgroundColor: '#fff', padding: 8,
  },
  square: { width: '100%', aspectRatio: 1 },
  noImage: { backgroundColor: '#eee' },
  badge: {
    position: 'absolute', top: 12, left: 12,
    backgroundColor: PLUM, paddingHorizontal: 6, paddingVertical: 2, borderRadius: 3,
  },
  badgeText: { color: '#fff', fontSize: 10, fontWeight: '700', letterSpacing: 0.5 },
  name: { fontWeight: '600', marginTop: 6 },
  meta: { color: '#555', marginTop: 4, fontSize: 12 },
  empty: { textAlign: 'center', marginTop: 48, color: '#555', paddingHorizontal: 24 },
});
