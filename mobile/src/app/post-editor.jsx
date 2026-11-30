import { View, Text, StyleSheet } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import AppHeader from '../components/AppHeader';

// Placeholder: tag items, write a caption and post the outfit (POST /outfits/:id/... routes still to be added)
export default function PostEditor() {
  const { outfitId } = useLocalSearchParams();
  return (
    <View style={styles.screen}>
      <AppHeader showBack />
      <View style={styles.body}>
        <Text style={styles.title}>Edit Post</Text>
        <Text style={styles.note}>Outfit #{outfitId}</Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  body: { flex: 1, alignItems: 'center', paddingTop: 24 },
  title: { fontSize: 18, fontWeight: '700' },
  note: { marginTop: 8, color: '#555' },
});
