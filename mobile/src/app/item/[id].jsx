import { useCallback, useState } from 'react';
import {
  View, Text, Image, ScrollView, Pressable, StyleSheet, Alert, ActivityIndicator,
} from 'react-native';
import { useLocalSearchParams, useFocusEffect, router } from 'expo-router';
import AppHeader from '../../components/AppHeader';
import { api } from '../../lib/api';
import { formatDate } from '../../lib/dates';

// One wardrobe item: photos, details, wear stats and tags.
// Opened from a tile on the Wardrobe tab; data comes from GET /items/:id.

const PLUM = '#3b2335';

const money = (n) => `$${Number(n).toFixed(2)}`;

// One "label: value" line; skipped when the value is empty
function Detail({ label, value }) {
  if (value == null || value === '') return null;
  return (
    <View style={styles.detailRow}>
      <Text style={styles.detailLabel}>{label}</Text>
      <Text style={styles.detailValue}>{value}</Text>
    </View>
  );
}

export default function ItemDetail() {
  const { id } = useLocalSearchParams();   // the [id] part of the URL
  const [item, setItem] = useState(null);

  useFocusEffect(useCallback(() => {
    api(`/items/${id}`)
      .then(setItem)
      .catch((err) => Alert.alert('Could not load this item', err.message));
  }, [id]));

  return (
    <View style={styles.screen}>
      <AppHeader showBack />

      {!item ? (
        <ActivityIndicator style={styles.loading} />
      ) : (
        <ScrollView contentContainerStyle={styles.content}>
          {/* Photos: swipe sideways when there's more than one */}
          {item.images.length > 0 ? (
            <ScrollView horizontal pagingEnabled showsHorizontalScrollIndicator={false} style={styles.photos}>
              {item.images.map((url) => (
                <Image key={url} source={{ uri: url }} style={styles.photo} resizeMode="contain" />
              ))}
            </ScrollView>
          ) : (
            <View style={[styles.photo, styles.noImage]} />
          )}

          <View style={styles.titleRow}>
            <Text style={styles.name}>{item.item_name}</Text>
            {item.is_listed ? (
              <View style={styles.badge}><Text style={styles.badgeText}>LISTED</Text></View>
            ) : null}
          </View>
          {item.brand ? <Text style={styles.brand}>{item.brand}</Text> : null}

          {/* Wear stats, calculated by the item_wear_stats view */}
          <View style={styles.stats}>
            <View style={styles.stat}>
              <Text style={styles.statNumber}>{item.wear_count}</Text>
              <Text style={styles.statLabel}>wears</Text>
            </View>
            <View style={styles.stat}>
              <Text style={styles.statNumber}>
                {item.cost_per_wear != null ? money(item.cost_per_wear) : '-'}
              </Text>
              <Text style={styles.statLabel}>per wear</Text>
            </View>
            <View style={styles.stat}>
              <Text style={styles.statNumber}>
                {item.purchase_price != null ? money(item.purchase_price) : '-'}
              </Text>
              <Text style={styles.statLabel}>paid</Text>
            </View>
          </View>

          <View style={styles.card}>
            <Detail label="Category" value={item.category} />
            <Detail label="Color" value={item.color} />
            <Detail label="Size" value={item.size} />
            <Detail
              label="Last worn"
              value={item.last_worn_on ? formatDate(item.last_worn_on) : 'Never worn'}
            />
          </View>

          {item.tags.length > 0 && (
            <View style={styles.tags}>
              {item.tags.map((tag) => (
                <View key={tag} style={styles.tag}><Text style={styles.tagText}>{tag}</Text></View>
              ))}
            </View>
          )}

          {item.notes ? (
            <View style={styles.card}>
              <Text style={styles.detailLabel}>Notes</Text>
              <Text style={styles.notes}>{item.notes}</Text>
            </View>
          ) : null}

          <Pressable style={styles.editButton} onPress={() => router.push(`/edit-item/${id}`)}>
            <Text style={styles.editText}>edit info</Text>
          </Pressable>
        </ScrollView>
      )}
    </View>
  );
}

const PHOTO_WIDTH = 280;

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  loading: { marginTop: 48 },
  content: { alignItems: 'center', paddingTop: 20, paddingBottom: 40, paddingHorizontal: 24 },
  photos: { width: PHOTO_WIDTH, flexGrow: 0 },
  photo: { width: PHOTO_WIDTH, aspectRatio: 1, backgroundColor: '#fff' },
  noImage: { backgroundColor: '#eee' },
  titleRow: { flexDirection: 'row', alignItems: 'center', gap: 8, marginTop: 16 },
  name: { fontSize: 20, fontWeight: '700' },
  brand: { color: '#555', marginTop: 2 },
  badge: { backgroundColor: PLUM, paddingHorizontal: 6, paddingVertical: 2, borderRadius: 3 },
  badgeText: { color: '#fff', fontSize: 10, fontWeight: '700', letterSpacing: 0.5 },
  stats: { flexDirection: 'row', alignSelf: 'stretch', marginTop: 20, backgroundColor: '#fff' },
  stat: { flex: 1, alignItems: 'center', paddingVertical: 12 },
  statNumber: { fontSize: 18, fontWeight: '700', color: PLUM },
  statLabel: { color: '#555', fontSize: 12, marginTop: 2 },
  card: { alignSelf: 'stretch', backgroundColor: '#fff', padding: 14, marginTop: 12 },
  detailRow: { flexDirection: 'row', justifyContent: 'space-between', paddingVertical: 4 },
  detailLabel: { fontWeight: '600', color: '#333' },
  detailValue: { color: '#333' },
  tags: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, alignSelf: 'stretch', marginTop: 12 },
  tag: { backgroundColor: '#e8dde5', paddingHorizontal: 10, paddingVertical: 4, borderRadius: 12 },
  tagText: { color: PLUM, fontSize: 13 },
  notes: { color: '#333', marginTop: 4 },
  // same outlined style as the "see tags" button on outfit/[id].jsx
  editButton: {
    alignSelf: 'stretch', borderWidth: 2, borderColor: '#555', backgroundColor: '#fff',
    paddingVertical: 8, alignItems: 'center', marginTop: 24,
  },
  editText: { fontSize: 16, fontWeight: '600' },
});
