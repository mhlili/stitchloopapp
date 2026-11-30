import {
  Modal, View, Text, Image, Pressable, FlatList, StyleSheet, ActivityIndicator,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

// "$24.90/1 = $24.90", like the mockup's wardrobe tiles
function costLine(item) {
  if (item.purchase_price == null || item.wear_count == null) return null;
  const price = `$${item.purchase_price.toFixed(2)}`;
  if (!item.wear_count) return `${price}, not worn yet`;
  return `${price}/${item.wear_count} = $${item.cost_per_wear.toFixed(2)}`;
}

// A sheet of wardrobe items that slides up over the screen.
// - Pick mode: tap items to tag or untag them (shows a check or a plus).
// - readOnly: just shows the items, for viewing a past outfit's tags.
export default function TagSheet({
  visible, onClose, title, items, loading = false,
  readOnly = false, selectedIds = [], onToggle, emptyText,
}) {
  const insets = useSafeAreaInsets();

  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose}>
      <View style={styles.backdrop}>
        <Pressable style={styles.dismissArea} onPress={onClose} accessibilityLabel="Close" />

        <View style={[styles.sheet, { paddingBottom: insets.bottom + 12 }]}>
          <View style={styles.header}>
            <Text style={styles.title}>{title}</Text>
            <Pressable style={styles.close} onPress={onClose} hitSlop={10} accessibilityLabel="Close">
              <Ionicons name="close-circle-outline" size={28} color="#000" />
            </Pressable>
          </View>

          {loading ? (
            <ActivityIndicator style={styles.loading} />
          ) : (
            <FlatList
              data={items}
              numColumns={2}
              keyExtractor={(item) => String(item.item_id)}
              contentContainerStyle={styles.grid}
              ListEmptyComponent={<Text style={styles.empty}>{emptyText}</Text>}
              renderItem={({ item }) => {
                const selected = selectedIds.includes(item.item_id);
                const cost = costLine(item);
                return (
                  <Pressable
                    style={styles.tile}
                    disabled={readOnly}
                    onPress={() => onToggle?.(item.item_id)}
                    accessibilityRole={readOnly ? undefined : 'checkbox'}
                    accessibilityState={readOnly ? undefined : { checked: selected }}
                    accessibilityLabel={item.item_name}
                  >
                    <View style={styles.imageWrap}>
                      {item.image_url
                        ? <Image source={{ uri: item.image_url }} style={styles.image} resizeMode="contain" />
                        : <View style={[styles.image, styles.noImage]} />}
                      {!readOnly && (
                        <View style={styles.mark}>
                          <Ionicons
                            name={selected ? 'checkmark-circle' : 'add-circle-outline'}
                            size={44}
                            color="#000"
                          />
                        </View>
                      )}
                    </View>
                    <Text style={styles.name} numberOfLines={1}>{item.item_name}</Text>
                    {cost && <Text style={styles.cost}>{cost}</Text>}
                  </Pressable>
                );
              }}
            />
          )}
        </View>
      </View>
    </Modal>
  );
}

const styles = StyleSheet.create({
  backdrop: { flex: 1, backgroundColor: 'rgba(0,0,0,0.25)' },
  dismissArea: { flex: 1 },
  sheet: { height: '62%', backgroundColor: '#dcdcdc' },
  header: { alignItems: 'center', justifyContent: 'center', paddingTop: 18, paddingBottom: 10 },
  title: { fontSize: 20, fontWeight: '700' },
  close: { position: 'absolute', right: 16, top: 14 },
  loading: { marginTop: 32 },
  grid: { paddingHorizontal: 18, paddingBottom: 12 },
  tile: { flex: 1, maxWidth: '50%', padding: 6 },
  imageWrap: { backgroundColor: '#fff' },
  image: { width: '100%', aspectRatio: 1 },
  noImage: { backgroundColor: '#eee' },
  mark: {
    ...StyleSheet.absoluteFillObject,
    alignItems: 'center',
    justifyContent: 'center',
  },
  name: { fontWeight: '700', fontSize: 12, marginTop: 6 },
  cost: { fontSize: 11, color: '#333' },
  empty: { textAlign: 'center', color: '#444', marginTop: 24, paddingHorizontal: 24 },
});
