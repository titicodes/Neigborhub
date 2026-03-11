import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../model/post_model.dart';

class PostProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<PostModel> _posts = [];
  bool _isLoading = false;

  List<PostModel> get posts => _posts;
  bool get isLoading => _isLoading;

  Future<void> loadPosts() async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('posts')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      _posts.clear();
      for (var doc in snapshot.docs) {
        _posts.add(PostModel.fromMap(doc.data()));
      }
    } catch (e) {
      debugPrint('Error loading posts: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Stream<List<PostModel>> getPostsStream() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => PostModel.fromMap(doc.data()))
        .toList());
  }

  Future<bool> createPost({
    required String authorId,
    required String authorName,
    String? authorPhotoUrl,
    required String content,
    List<String> imageUrls = const [],
    String? location,
  }) async {
    try {
      final post = PostModel(
        id: const Uuid().v4(),
        authorId: authorId,
        authorName: authorName,
        authorPhotoUrl: authorPhotoUrl,
        content: content,
        imageUrls: imageUrls,
        createdAt: DateTime.now(),
        location: location,
      );

      await _firestore.collection('posts').doc(post.id).set(post.toMap());
      _posts.insert(0, post);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error creating post: $e');
      return false;
    }
  }

  Future<void> toggleLike(String postId, String userId) async {
    try {
      final postRef = _firestore.collection('posts').doc(postId);
      final doc = await postRef.get();

      if (doc.exists) {
        final post = PostModel.fromMap(doc.data()!);
        List<String> updatedLikes = List.from(post.likes);

        if (updatedLikes.contains(userId)) {
          updatedLikes.remove(userId);
        } else {
          updatedLikes.add(userId);
        }

        await postRef.update({'likes': updatedLikes});

        final index = _posts.indexWhere((p) => p.id == postId);
        if (index != -1) {
          _posts[index] = PostModel.fromMap({
            ...doc.data()!,
            'likes': updatedLikes,
          });
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error toggling like: $e');
    }
  }

  Future<void> addComment({
    required String postId,
    required String authorId,
    required String authorName,
    String? authorPhotoUrl,
    required String content,
  }) async {
    try {
      final comment = CommentModel(
        id: const Uuid().v4(),
        postId: postId,
        authorId: authorId,
        authorName: authorName,
        authorPhotoUrl: authorPhotoUrl,
        content: content,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(comment.id)
          .set(comment.toMap());

      await _firestore.collection('posts').doc(postId).update({
        'commentCount': FieldValue.increment(1),
      });

      notifyListeners();
    } catch (e) {
      debugPrint('Error adding comment: $e');
    }
  }

  Stream<List<CommentModel>> getCommentsStream(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => CommentModel.fromMap(doc.data()))
        .toList());
  }

  Future<void> deletePost(String postId) async {
    try {
      await _firestore.collection('posts').doc(postId).delete();
      _posts.removeWhere((post) => post.id == postId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting post: $e');
    }
  }
}