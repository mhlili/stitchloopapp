import { useCallback, useState } from 'react';
import {
  View, Text, Image, FlatList, Pressable, StyleSheet, Alert, RefreshControl,
} from 'react-native';
import { useFocusEffect } from 'expo-router';
import { api } from '../../lib/api';

// The Community tab, matching the Figma: a plum bar with three tabs.
//   All          -> every outfit post        (GET /posts)
//   Friends      -> posts from people I follow (GET /feed)
//   Transactions -> the marketplace           (GET /listings)
const TABS = [
  { key: 'all', label: 'All', path: '/posts' },
  { key: 'friends', label: 'Friends', path: '/feed' },
  { key: 'transactions', label: 'Transactions', path: '/listings' },
];

const PLUM = '#3b2335';

export default function Community() {
  const [tab, setTab] = useState('all');
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(false);

  const load = useCallback(async (key) => {
    const { path } = TABS.find((t) => t.key === key);
    setLoading(true);
    try {
      setRows(await api(path));
    } catch (err) {
      Alert.alert('Could not load this tab', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  // Reload whenever this screen comes into view or the tab changes
  useFocusEffect(useCallback(() => { load(tab); }, [load, tab]));

  function switchTab(key) {
    if (key === tab) return;
    setRows([]); // clear the old tab's rows so posts and listings never mix
    setTab(key);
  }

  // ---- Transactions (marketplace) ----
  function confirmPurchase(listing) {
    Alert.alert(
      'Buy this item?',
      `${listing.item_name} for $${listing.price.toFixed(2)} from @${listing.seller}`,
      [
        { text: 'Cancel', style: 'cancel' },
        { text: 'Buy', onPress: () => purchase(listing) },
      ]
    );
  }

  async function purchase(listing) {
    try {
      await api(`/listings/${listing.listing_id}/purchase`, { method: 'POST' });
      setRows((prev) => prev.filter((l) => l.listing_id !== listing.listing_id));
      Alert.alert('Purchased', `${listing.item_name} is now in your wardrobe.`);
    } catch (err) {
      // e.g. "Listing is no longer available" from the stored procedure
      Alert.alert('Purchase failed', err.message);
      load('transactions');
    }
  }

  const isMarket = tab === 'transactions';

  const emptyText = {
    all: 'No outfits have been posted yet.',
    friends: 'Follow people to see their outfits here.',
    transactions: 'Nothing is for sale yet. Check back after people list items.',
  }[tab];

  return (
    <View style={styles.screen}>
      <View style={styles.tabBar}>
        {TABS.map((t) => (
          <Pressable key={t.key} onPress={() => switchTab(t.key)} style={styles.tab}>
            <Text style={[styles.tabText, tab === t.key && styles.tabTextActive]}>
              {t.label}
            </Text>
          </Pressable>
        ))}
      </View>

      <FlatList
        key={tab} // remount when switching so the grid resets cleanly
        contentContainerStyle={styles.content}
        data={rows}
        numColumns={2}
        keyExtractor={(r) => String(isMarket ? r.listing_id : r.post_id)}
        refreshControl={<RefreshControl refreshing={loading} onRefresh={() => load(tab)} />}
        ListEmptyComponent={!loading && <Text style={styles.empty}>{emptyText}</Text>}
        renderItem={({ item }) => (isMarket ? (
          <Pressable style={styles.card} onPress={() => confirmPurchase(item)}>
            {item.image_url
              ? <Image source={{ uri: item.image_url }} style={styles.square} resizeMode="contain" />
              : <View style={[styles.square, styles.noImage]} />}
            <Text style={styles.name} numberOfLines={1}>{item.item_name}</Text>
            <Text style={styles.meta}>${item.price.toFixed(2)}</Text>
          </Pressable>
        ) : (
          <View style={styles.card}>
            <Image source={{ uri: item.photo_url }} style={styles.outfit} resizeMode="cover" />
            <Text style={styles.meta} numberOfLines={1}>@{item.username}</Text>
          </View>
        ))}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  tabBar: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    backgroundColor: PLUM,
    paddingVertical: 12,
  },
  tab: { paddingHorizontal: 8 },
  tabText: { color: '#c9b8c4', fontSize: 18, fontWeight: '700' },
  tabTextActive: { color: '#fff' },
  content: { padding: 10 },
  card: {
    flex: 1, margin: 6, maxWidth: '50%',
    backgroundColor: '#fff', padding: 8,
  },
  outfit: { width: '100%', aspectRatio: 3 / 4, backgroundColor: '#eee' },
  square: { width: '100%', aspectRatio: 1 },
  noImage: { backgroundColor: '#eee' },
  name: { fontWeight: '600', marginTop: 6 },
  meta: { color: '#555', marginTop: 4 },
  empty: { textAlign: 'center', marginTop: 48, color: '#555', paddingHorizontal: 24 },
});
