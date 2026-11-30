import { useCallback, useState } from 'react';
import {
  View, Text, Image, Pressable, FlatList, StyleSheet, Alert, RefreshControl,
} from 'react-native';
import { router, useFocusEffect } from 'expo-router';
import AppHeader from '../components/AppHeader';
import { api } from '../lib/api';
import { formatDate } from '../lib/dates';

export default function History() {
  const [outfits, setOutfits] = useState([]);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      setOutfits(await api('/outfits'));
    } catch (err) {
      Alert.alert('Could not load your past outfits', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useFocusEffect(useCallback(() => { load(); }, [load]));

  return (
    <View style={styles.screen}>
      <AppHeader showBack />
      <FlatList
        data={outfits}
        numColumns={2}
        keyExtractor={(o) => String(o.outfit_id)}
        contentContainerStyle={styles.grid}
        refreshControl={<RefreshControl refreshing={loading} onRefresh={load} />}
        ListHeaderComponent={<Text style={styles.title}>Past Outfits</Text>}
        ListEmptyComponent={!loading && (
          <Text style={styles.empty}>No outfits yet. Add today’s outfit from the home screen.</Text>
        )}
        renderItem={({ item }) => (
          <Pressable
            style={styles.tile}
            onPress={() => router.push(`/outfit/${item.outfit_id}`)}
            accessibilityLabel={`Outfit from ${formatDate(item.worn_on)}`}
          >
            <Image source={{ uri: item.photo_url }} style={styles.photo} resizeMode="cover" />
            <Text style={styles.date}>{formatDate(item.worn_on)}</Text>
          </Pressable>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  grid: { paddingHorizontal: 18, paddingBottom: 24 },
  title: { fontSize: 18, fontWeight: '700', textAlign: 'center', marginVertical: 16 },
  tile: { flex: 1, maxWidth: '50%', padding: 6 },
  photo: { width: '100%', aspectRatio: 3 / 4, backgroundColor: '#e6e6e6' },
  date: { fontSize: 12, color: '#333', marginTop: 4 },
  empty: { textAlign: 'center', color: '#555', marginTop: 32, paddingHorizontal: 24 },
});