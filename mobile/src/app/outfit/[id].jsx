import { useCallback, useState } from 'react';
import {
  View, Text, Image, Pressable, StyleSheet, Alert, ActivityIndicator, ScrollView,
} from 'react-native';
import { useLocalSearchParams, useFocusEffect } from 'expo-router';
import AppHeader from '../../components/AppHeader';
import TagSheet from '../../components/TagSheet';
import { api } from '../../lib/api';
import { formatDate } from '../../lib/dates';

// One past outfit: photo, caption, date, and a read-only list of its tagged items
export default function OutfitDetail() {
  const { id } = useLocalSearchParams();
  const [outfit, setOutfit] = useState(null);
  const [tagsOpen, setTagsOpen] = useState(false);

  useFocusEffect(useCallback(() => {
    api(`/outfits/${id}`)
      .then(setOutfit)
      .catch((err) => Alert.alert('Could not load this outfit', err.message));
  }, [id]));

  return (
    <View style={styles.screen}>
      <AppHeader showBack />

      {!outfit ? (
        <ActivityIndicator style={styles.loading} />
      ) : (
        <ScrollView contentContainerStyle={styles.content}>
          <Text style={styles.caption}>{outfit.caption || 'Outfit of the Day'}</Text>
          <Text style={styles.date}>{formatDate(outfit.worn_on)}</Text>

          <Image source={{ uri: outfit.photo_url }} style={styles.photo} resizeMode="cover" />

          <Pressable style={styles.button} onPress={() => setTagsOpen(true)}>
            <Text style={styles.buttonText}>see tags</Text>
          </Pressable>
        </ScrollView>
      )}

      <TagSheet
        visible={tagsOpen}
        onClose={() => setTagsOpen(false)}
        title="Outfit Items"
        items={outfit?.items ?? []}
        readOnly
        emptyText="No wardrobe items were tagged in this outfit."
      />
    </View>
  );
}

const PHOTO_WIDTH = 250;

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  loading: { marginTop: 48 },
  content: { alignItems: 'center', paddingTop: 20, paddingBottom: 40, paddingHorizontal: 32 },
  caption: { fontSize: 18, fontWeight: '700', fontStyle: 'italic', textAlign: 'center' },
  date: { color: '#555', marginTop: 4, marginBottom: 16 },
  photo: { width: PHOTO_WIDTH, aspectRatio: 3 / 4, backgroundColor: '#e6e6e6' },
  button: {
    alignSelf: 'stretch',
    borderWidth: 2,
    borderColor: '#555',
    backgroundColor: '#fff',
    paddingVertical: 8,
    alignItems: 'center',
    marginTop: 24,
  },
  buttonText: { fontSize: 16, fontWeight: '600' },
});
