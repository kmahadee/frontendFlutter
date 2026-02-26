import 'package:flutter/material.dart';

class CardFlipAnimation extends StatefulWidget {
  final Widget front;
  final Widget back;
  final bool isFlipped;
  final VoidCallback? onTap;
  final Duration duration;

  const CardFlipAnimation({
    super.key,
    required this.front,
    required this.back,
    this.isFlipped = false,
    this.onTap,
    this.duration = const Duration(milliseconds: 600),
  });

  @override
  State<CardFlipAnimation> createState() => _CardFlipAnimationState();
}

class _CardFlipAnimationState extends State<CardFlipAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
      value: widget.isFlipped ? 1.0 : 0.0,
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void didUpdateWidget(CardFlipAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFlipped != oldWidget.isFlipped) {
      if (widget.isFlipped) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void toggleFlip() {
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: toggleFlip,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final isFront = _animation.value < 0.5;
          final rotation = _animation.value * 180.0;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(rotation * (3.14159 / 180.0)),
            child: isFront ? widget.front : widget.back,
          );
        },
      ),
    );
  }
}

// import 'package:flutter/material.dart';

// class CardFlipAnimation extends StatefulWidget {
//   final Widget front;
//   final Widget back;
//   final bool isFlipped;
//   final VoidCallback? onTap;
//   final Duration duration;

//   const CardFlipAnimation({
//     super.key,
//     required this.front,
//     required this.back,
//     this.isFlipped = false,
//     this.onTap,
//     this.duration = const Duration(milliseconds: 600),
//   });

//   @override
//   State<CardFlipAnimation> createState() => _CardFlipAnimationState();
// }

// class _CardFlipAnimationState extends State<CardFlipAnimation>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _animation;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       duration: widget.duration,
//       vsync: this,
//       value: widget.isFlipped ? 1.0 : 0.0,
//     );
//     _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(
//         parent: _controller,
//         curve: Curves.easeInOut,
//       ),
//     );
//   }

//   @override
//   void didUpdateWidget(CardFlipAnimation oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.isFlipped != oldWidget.isFlipped) {
//       if (widget.isFlipped) {
//         _controller.forward();
//       } else {
//         _controller.reverse();
//       }
//     }
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   void toggleFlip() {
//     if (_controller.isCompleted) {
//       _controller.reverse();
//     } else {
//       _controller.forward();
//     }
//     widget.onTap?.call();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: toggleFlip,
//       child: AnimatedBuilder(
//         animation: _animation,
//         builder: (context, child) {
//           final isFront = _animation.value < 0.5;
//           final rotation = _animation.value * 180.0;

//           return Transform(
//             alignment: Alignment.center,
//             transform: Matrix4.identity()
//               ..setEntry(3, 2, 0.001) // Perspective
//               ..rotateY(rotation * (3.14159 / 180.0)),
//             child: isFront ? widget.front : widget.back,
//           );
//         },
//       ),
//     );
//   }
// }