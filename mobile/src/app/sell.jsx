import { useCallback, useState } from 'react';
import {
  View, Text, Image, Pressable, FlatList, Modal, TextInput, StyleSheet, Alert,
  ActivityIndicator, RefreshControl, KeyboardAvoidingView, Platform,
} from 'react-native';
import { useFocusEffect } from 'expo-router';
import AppHeader from '../components/AppHeader';
import { api } from '../lib/api';

const money = (n) => `$${Number(n).toFixed(2)}`;

// "$68.00/1 = $68.00" like the wardrobe tiles, or "$40.00, never worn"
function costLine(item) {
  if (item.purchase_price == null) return item.wear_count ? null : 'never worn';
  if (!item.wear_count) return `${money(item.purchase_price)}, never worn`;
  return `${money(item.purchase_price)}/${item.wear_count} = ${money(item.cost_per_wear)}`;
}

// Sell: my active listings (with a way to take each down), then every
// unlisted item in my closet with a way to list it at any price.
// Bottom of the Closet lists with source 'closet'; this screen uses 'manual'.
export default function Sell() {
  const [listings, setListings] = useState(null);  // my active listings
  const [items, setItems] = useState([]);          // my unlisted items
  const [loading, setLoading] = useState(true);
  const [listing, setListing] = useState(null);    // the item being listed
  const [price, setPrice] = useState('');
  const [saving, setSaving] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const [mine, wardrobe] = await Promise.all([api('/listings/mine'), api('/items')]);
      setListings(mine);
      setItems(wardrobe.filter((i) => !i.is_listed));
    } catch (err) {
      Alert.alert('Could not load your storefront', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useFocusEffect(useCallback(() => { load(); }, [load]));

  function openListing(item) {
    setListing(item);
    // Same suggestion as Bottom of the Closet: half of what they paid
    setPrice(item.purchase_price ? (item.purchase_price / 2).toFixed(2) : '');
  }

  async function listItem() {
    const amount = Number(price);
    if (!Number.isFinite(amount) || amount <= 0) {
      Alert.alert('Enter a price', 'The price needs to be more than $0.');
      return;
    }
    setSaving(true);
    try {
      await api('/listings', {
        method: 'POST',
        body: { item_id: listing.item_id, price: Math.round(amount * 100) / 100, source: 'manual' },
      });
      const name = listing.item_name;
      setListing(null);
      await load();
      Alert.alert('Listed', `${name} is now on your storefront for ${money(amount)}.`);
    } catch (err) {
      Alert.alert('Could not list this item', err.message);
    } finally {
      setSaving(false);
    }
  }

  async function confirmTakeDown(l) {
    try {
      await api(`/listings/${l.listing_id}`, { method: 'DELETE' });
      await load();
    } catch (err) {
      Alert.alert('Could not take down this listing', err.message);
    }
  }

  function takeDown(l) {
    const message = `${l.item_name} goes back to your closet.`;
    // Alert buttons don't render in web mode, so use the browser's confirm there
    if (Platform.OS === 'web') {
      if (window.confirm(`Take down this listing? ${message}`)) confirmTakeDown(l);
      return;
    }
    Alert.alert('Take down this listing?', message, [
      { text: 'Keep it listed', style: 'cancel' },
      { text: 'Take down', style: 'destructive', onPress: () => confirmTakeDown(l) },
    ]);
  }

  const storefront = listings && (
    <View>
      <Text style={styles.title}>Your storefront</Text>
      {listings.length === 0 ? (
        <Text style={styles.empty}>Nothing listed yet. Pick an item below to start selling.</Text>
      ) : (
        <FlatList
          horizontal
          data={listings}
          keyExtractor={(l) => String(l.listing_id)}
          contentContainerStyle={styles.shelf}
          showsHorizontalScrollIndicator={false}
          renderItem={({ item: l }) => (
            <View style={styles.shelfTile}>
              <View style={styles.imageWrap}>
                {l.image_url
                  ? <Image source={{ uri: l.image_url }} style={styles.image} resizeMode="contain" />
                  : <View style={[styles.image, styles.noImage]} />}
              </View>
              <Text style={styles.name} numberOfLines={1}>{l.item_name}</Text>
              <Text style={styles.cost}>{money(l.price)}</Text>
              <Pressable
                style={styles.listButton}
                onPress={() => takeDown(l)}
                accessibilityLabel={`Take down ${l.item_name}`}
              >
                <Text style={styles.listButtonText}>take down</Text>
              </Pressable>
            </View>
          )}
        />
      )}
      <Text style={styles.title}>List from your closet</Text>
    </View>
  );

  return (
    <View style={styles.screen}>
      <AppHeader showBack />

      {!listings ? (
        <ActivityIndicator style={styles.loading} />
      ) : (
        <FlatList
          data={items}
          numColumns={2}
          keyExtractor={(item) => String(item.item_id)}
          contentContainerStyle={styles.grid}
          refreshControl={<RefreshControl refreshing={loading} onRefresh={load} />}
          ListHeaderComponent={storefront}
          ListEmptyComponent={
            <Text style={styles.empty}>Everything in your closet is already listed.</Text>
          }
          renderItem={({ item }) => {
            const cost = costLine(item);
            return (
              <View style={styles.tile}>
                <View style={styles.imageWrap}>
                  {item.image_url
                    ? <Image source={{ uri: item.image_url }} style={styles.image} resizeMode="contain" />
                    : <View style={[styles.image, styles.noImage]} />}
                </View>
                <Text style={styles.name} numberOfLines={1}>{item.item_name}</Text>
                {cost && <Text style={styles.cost}>{cost}</Text>}
                <Pressable
                  style={styles.listButton}
                  onPress={() => openListing(item)}
                  accessibilityLabel={`List ${item.item_name}`}
                >
                  <Text style={styles.listButtonText}>list it</Text>
                </Pressable>
              </View>
            );
          }}
        />
      )}

      <Modal visible={listing !== null} transparent animationType="fade" onRequestClose={() => setListing(null)}>
        <KeyboardAvoidingView
          style={styles.backdrop}
          behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        >
          <View style={styles.card}>
            <Text style={styles.cardTitle} numberOfLines={2}>List {listing?.item_name}</Text>
            {listing?.purchase_price != null && (
              <Text style={styles.cardNote}>Suggested: half of the {money(listing.purchase_price)} you paid</Text>
            )}
            <View style={styles.priceRow}>
              <Text style={styles.dollar}>$</Text>
              <TextInput
                style={styles.priceInput}
                value={price}
                onChangeText={setPrice}
                keyboardType="decimal-pad"
                placeholder="0.00"
                autoFocus
                accessibilityLabel="Price"
              />
            </View>
            <View style={styles.cardButtons}>
              <Pressable style={styles.cardButton} onPress={() => setListing(null)} disabled={saving}>
                <Text style={styles.cardButtonText}>Cancel</Text>
              </Pressable>
              <Pressable style={[styles.cardButton, styles.primary]} onPress={listItem} disabled={saving}>
                {saving
                  ? <ActivityIndicator color="#fff" />
                  : <Text style={[styles.cardButtonText, styles.primaryText]}>List it</Text>}
              </Pressable>
            </View>
          </View>
        </KeyboardAvoidingView>
      </Modal>
    </View>
  );
}

// Matches warnings.jsx so the two listing flows look like one feature
const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  loading: { marginTop: 48 },
  grid: { paddingHorizontal: 18, paddingBottom: 32 },
  title: { fontSize: 18, fontWeight: '700', textAlign: 'center', marginVertical: 16 },
  shelf: { paddingHorizontal: 6, gap: 4 },
  shelfTile: { width: 130, padding: 6 },
  tile: { flex: 1, maxWidth: '50%', padding: 6 },
  imageWrap: { backgroundColor: '#fff' },
  image: { width: '100%', aspectRatio: 1 },
  noImage: { backgroundColor: '#eee' },
  name: { fontWeight: '700', fontSize: 12, marginTop: 6 },
  cost: { fontSize: 11, color: '#333' },
  listButton: {
    borderWidth: 2,
    borderColor: '#555',
    backgroundColor: '#fff',
    paddingVertical: 4,
    alignItems: 'center',
    marginTop: 6,
  },
  listButtonText: { fontSize: 13, fontWeight: '600' },
  empty: { textAlign: 'center', color: '#555', marginTop: 8, marginBottom: 8, paddingHorizontal: 24 },
  backdrop: {
    flex: 1,
    backgroundColor: 'rgba(0,0,0,0.35)',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  card: { alignSelf: 'stretch', backgroundColor: '#fff', padding: 20 },
  cardTitle: { fontSize: 17, fontWeight: '700', textAlign: 'center' },
  cardNote: { fontSize: 12, color: '#555', textAlign: 'center', marginTop: 4 },
  priceRow: {
    flexDirection: 'row',
    alignItems: 'center',
    borderWidth: 2,
    borderColor: '#555',
    paddingHorizontal: 10,
    marginTop: 16,
  },
  dollar: { fontSize: 18, fontWeight: '600' },
  priceInput: { flex: 1, fontSize: 18, paddingVertical: 8, paddingLeft: 4 },
  cardButtons: { flexDirection: 'row', gap: 10, marginTop: 16 },
  cardButton: {
    flex: 1,
    borderWidth: 2,
    borderColor: '#555',
    paddingVertical: 8,
    alignItems: 'center',
    justifyContent: 'center',
  },
  cardButtonText: { fontSize: 15, fontWeight: '600' },
  primary: { backgroundColor: '#000', borderColor: '#000' },
  primaryText: { color: '#fff' },
});
