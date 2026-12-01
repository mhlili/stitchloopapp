import { useCallback, useState } from 'react';
import {
  View, Text, Image, FlatList, Pressable, Modal, StyleSheet, Alert,
  RefreshControl, ActivityIndicator,
} from 'react-native';
import { useFocusEffect } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { api } from '../../lib/api';
import { formatDate } from '../../lib/dates';

// The Community tab, matching the Figma: a plum bar with three tabs.
//   All          -> every outfit post          (GET /posts)
//   Friends      -> posts from people I follow (GET /feed)
//   Transactions -> a second bar with two sections:
//                     Market  -> everyone else's listings (GET /listings)
//                     History -> what I've sold and bought (GET /users/me/transactions)
const TABS = [
  { key: 'all', label: 'All' },
  { key: 'friends', label: 'Friends' },
  { key: 'transactions', label: 'Transactions' },
];
const SECTIONS = [
  { key: 'market', label: 'Market' },
  { key: 'history', label: 'History' },
];

const PLUM = '#3b2335';
const LIGHT_PLUM = '#a98aa0';

const money = (n) => `$${Number(n).toFixed(2)}`;

// Which API path to load for a tab (and, on Transactions, its section)
function pathFor(tab, section) {
  if (tab === 'all') return '/posts';
  if (tab === 'friends') return '/feed';
  return section === 'market' ? '/listings' : '/users/me/transactions';
}

export default function Community() {
  const [tab, setTab] = useState('all');
  const [section, setSection] = useState('market'); // only used on Transactions
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(false);
  const [selected, setSelected] = useState(null);   // the listing in the buy popup
  const [buying, setBuying] = useState(false);

  const load = useCallback(async (t, s) => {
    setLoading(true);
    try {
      setRows(await api(pathFor(t, s)));
    } catch (err) {
      Alert.alert('Could not load this tab', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  // Reload whenever this screen comes into view or the tab/section changes
  useFocusEffect(useCallback(() => { load(tab, section); }, [load, tab, section]));

  function switchTab(key) {
    if (key === tab) return;
    setRows([]); // clear the old tab's rows so posts and listings never mix
    setTab(key);
  }

  function switchSection(key) {
    if (key === section) return;
    setRows([]);
    setSection(key);
  }

  // ---- Transactions > Market ----
  async function buy() {
    const listing = selected;
    setBuying(true);
    try {
      await api(`/listings/${listing.listing_id}/purchase`, { method: 'POST' });
      setRows((prev) => prev.filter((l) => l.listing_id !== listing.listing_id));
      setSelected(null);
      Alert.alert('Purchased', `${listing.item_name} is now in your wardrobe.`);
    } catch (err) {
      // e.g. "Listing is no longer available" from the stored procedure
      setSelected(null);
      Alert.alert('Purchase failed', err.message);
      load('transactions', 'market');
    } finally {
      setBuying(false);
    }
  }

  const view = tab === 'transactions' ? section : 'posts'; // 'posts' | 'market' | 'history'

  const emptyText = {
    all: 'No outfits have been posted yet.',
    friends: 'Follow people to see their outfits here.',
    market: 'Nothing is for sale yet. Check back after people list items.',
    history: 'No purchases or sales yet. Items you buy or sell in the market show up here.',
  }[tab === 'transactions' ? section : tab];

  function keyFor(r) {
    if (view === 'market') return String(r.listing_id);
    if (view === 'history') return `${r.type}-${r.transaction_id}`;
    return String(r.post_id);
  }

  function renderRow({ item }) {
    if (view === 'market') {
      return (
        <Pressable
          style={styles.card}
          onPress={() => setSelected(item)}
          accessibilityLabel={`${item.item_name}, ${money(item.price)}`}
        >
          {item.image_url
            ? <Image source={{ uri: item.image_url }} style={styles.square} resizeMode="contain" />
            : <View style={[styles.square, styles.noImage]} />}
          <Text style={styles.name} numberOfLines={1}>{item.item_name}</Text>
          <Text style={styles.meta}>{money(item.price)}</Text>
        </Pressable>
      );
    }

    if (view === 'history') {
      const sold = item.type === 'sold';
      return (
        <View style={[styles.historyCard, sold ? styles.soldCard : styles.boughtCard]}>
          {item.image_url
            ? <Image source={{ uri: item.image_url }} style={styles.historyImage} resizeMode="contain" />
            : <View style={[styles.historyImage, styles.noImage]} />}
          <View style={styles.historyText}>
            <Text style={styles.historyName} numberOfLines={2}>{item.item_name}</Text>
            <Text style={styles.historyPrice}>{money(item.price)}</Text>
            <Text style={styles.historyLabel}>{sold ? 'Sold to:' : 'Bought from:'}</Text>
            <Text style={styles.historyUser}>@{item.other_username}</Text>
            <Text style={styles.historyDate}>{formatDate(item.purchased_at)}</Text>
          </View>
        </View>
      );
    }

    return (
      <View style={styles.card}>
        <Image source={{ uri: item.photo_url }} style={styles.outfit} resizeMode="cover" />
        <Text style={styles.meta} numberOfLines={1}>@{item.username}</Text>
      </View>
    );
  }

  return (
    <View style={styles.screen}>
      <View style={styles.tabBar}>
        {TABS.map((t) => (
          <Pressable
            key={t.key}
            onPress={() => switchTab(t.key)}
            style={styles.tab}
            accessibilityRole="tab"
            accessibilityState={{ selected: tab === t.key }}
          >
            <Text style={[styles.tabText, tab === t.key && styles.tabTextActive]}>
              {t.label}
            </Text>
          </Pressable>
        ))}
      </View>

      {tab === 'transactions' && (
        <View style={styles.subBar}>
          {SECTIONS.map((s) => (
            <Pressable
              key={s.key}
              onPress={() => switchSection(s.key)}
              hitSlop={8}
              accessibilityRole="tab"
              accessibilityState={{ selected: section === s.key }}
            >
              <Text style={[styles.subTabText, section === s.key && styles.subTabTextActive]}>
                {s.label}
              </Text>
            </Pressable>
          ))}
        </View>
      )}

      <FlatList
        key={view} // remount when switching so the layout resets cleanly
        contentContainerStyle={view === 'history' ? styles.historyContent : styles.content}
        data={rows}
        numColumns={view === 'history' ? 1 : 2}
        keyExtractor={keyFor}
        refreshControl={<RefreshControl refreshing={loading} onRefresh={() => load(tab, section)} />}
        ListEmptyComponent={!loading && <Text style={styles.empty}>{emptyText}</Text>}
        renderItem={renderRow}
      />

      <Modal visible={selected !== null} transparent animationType="fade" onRequestClose={() => setSelected(null)}>
        <View style={styles.backdrop}>
          <View style={styles.popup}>
            <Pressable
              style={styles.close}
              onPress={() => setSelected(null)}
              disabled={buying}
              hitSlop={10}
              accessibilityLabel="Close"
            >
              <Ionicons name="close-circle-outline" size={30} color="#000" />
            </Pressable>

            {selected?.image_url
              ? <Image source={{ uri: selected.image_url }} style={styles.popupImage} resizeMode="contain" />
              : <View style={[styles.popupImage, styles.noImage]} />}

            <Text style={styles.popupText}>
              Do you want <Text style={styles.bold}>{selected?.item_name}</Text> for{' '}
              <Text style={styles.bold}>{selected && money(selected.price)}</Text>?
            </Text>
            <Text style={styles.popupDetail}>
              Sold by @{selected?.seller}{selected?.size ? `, size ${selected.size}` : ''}
            </Text>

            <Pressable style={styles.buyButton} onPress={buy} disabled={buying}>
              {buying
                ? <ActivityIndicator color="#1f3a12" />
                : <Text style={styles.buyText}>BUY</Text>}
            </Pressable>
          </View>
        </View>
      </Modal>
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
  subBar: {
    flexDirection: 'row',
    gap: 20,
    backgroundColor: LIGHT_PLUM,
    paddingHorizontal: 24,
    paddingVertical: 8,
  },
  subTabText: { fontSize: 17, fontWeight: '600', color: PLUM },
  subTabTextActive: { color: '#fff' },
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

  // History cards: pink for sold, blue for bought, like the Figma's offer cards
  historyContent: { padding: 16, gap: 14 },
  historyCard: { flexDirection: 'row', gap: 14, padding: 14 },
  soldCard: { backgroundColor: '#f1dbe5' },
  boughtCard: { backgroundColor: '#dde5f2' },
  historyImage: { width: 100, height: 100, backgroundColor: '#fff' },
  historyText: { flex: 1, justifyContent: 'center' },
  historyName: { fontWeight: '700', fontSize: 13 },
  historyPrice: { fontSize: 12, color: '#333', marginBottom: 8 },
  historyLabel: { fontWeight: '700', fontSize: 12 },
  historyUser: { fontSize: 12, color: '#333' },
  historyDate: { fontSize: 11, color: '#555', marginTop: 6 },

  // Buy popup, like the Figma's "send offer" popup
  backdrop: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.25)',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  popup: {
    alignSelf: 'stretch',
    backgroundColor: '#fff',
    borderWidth: 1,
    borderColor: '#222',
    borderRadius: 6,
    alignItems: 'center',
    padding: 24,
  },
  close: { position: 'absolute', top: -14, left: -14, backgroundColor: '#fff', borderRadius: 15 },
  popupImage: { width: '75%', aspectRatio: 1 },
  popupText: { fontSize: 14, textAlign: 'center', marginTop: 16 },
  bold: { fontWeight: '700' },
  popupDetail: { fontSize: 12, color: '#555', marginTop: 4 },
  buyButton: {
    backgroundColor: '#cfe8a0',
    paddingVertical: 10,
    paddingHorizontal: 40,
    borderRadius: 3,
    marginTop: 16,
    minWidth: 140,
    alignItems: 'center',
  },
  buyText: { fontWeight: '700', color: '#1f3a12', letterSpacing: 0.5 },
});