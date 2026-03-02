import 'package:flutter/material.dart';

class KPopLogo extends StatelessWidget {
  final double size;
  
  const KPopLogo({Key? key, this.size = 28}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 2,
      height: size,
      child: Stack(
        children: [
          // TWICE Candy Bong inspired circle
          Positioned(
            left: 0,
            top: size * 0.1,
            child: Container(
              width: size * 0.8,
              height: size * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFF6B9D), // TWICE pink
                    Color(0xFFC66FBC), // TWICE light pink
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFFF6B9D).withOpacity(0.3),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: size * 0.4,
                  height: size * 0.4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ),
            ),
          ),
          
          // LE SSERAFIF inspired diamond/fearless symbol
          Positioned(
            right: 0,
            top: size * 0.1,
            child: Container(
              width: size * 0.8,
              height: size * 0.8,
              child: Transform.rotate(
                angle: 0.785, // 45 degrees
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF4A90E2), // LE SSERAFIM blue
                        Color(0xFF7B68EE), // LE SSERAFIM purple
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF4A90E2).withOpacity(0.3),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.flash_on,
                      color: Colors.white,
                      size: size * 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Connecting bridge with "T" and "L" letters
          Positioned(
            left: size * 0.3,
            top: size * 0.35,
            child: Container(
              width: size * 0.4,
              height: size * 0.3,
              child: Stack(
                children: [
                  // T for TWICE
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Container(
                      width: size * 0.2,
                      height: size * 0.02,
                      color: Color(0xFFFF6B9D),
                    ),
                  ),
                  Positioned(
                    left: size * 0.08,
                    top: 0,
                    child: Container(
                      width: size * 0.02,
                      height: size * 0.2,
                      color: Color(0xFFFF6B9D),
                    ),
                  ),
                  // L for LE SSERAFIM
                  Positioned(
                    left: size * 0.2,
                    top: size * 0.1,
                    child: Container(
                      width: size * 0.02,
                      height: size * 0.15,
                      color: Color(0xFF4A90E2),
                    ),
                  ),
                  Positioned(
                    left: size * 0.2,
                    bottom: 0,
                    child: Container(
                      width: size * 0.15,
                      height: size * 0.02,
                      color: Color(0xFF4A90E2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Alternative simpler logo version
class SimpleKPopLogo extends StatelessWidget {
  final double size;
  
  const SimpleKPopLogo({Key? key, this.size = 28}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.2),
        gradient: LinearGradient(
          colors: [
            Color(0xFFFF6B9D), // TWICE pink
            Color(0xFF4A90E2), // LE SSERAFIM blue
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFFF6B9D).withOpacity(0.3),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          'KT',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
            letterSpacing: -1,
          ),
        ),
      ),
    );
  }
}

// Circular badge style logo
class BadgeKPopLogo extends StatelessWidget {
  final double size;
  
  const BadgeKPopLogo({Key? key, this.size = 28}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFFFF6B9D), // TWICE pink
            Color(0xFFC66FBC), // TWICE light pink
            Color(0xFF4A90E2), // LE SSERAFIM blue
            Color(0xFF7B68EE), // LE SSERAFIM purple
          ],
          stops: [0.0, 0.3, 0.7, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFFF6B9D).withOpacity(0.4),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Stack(
          children: [
            // Heart symbol for TWICE
            Positioned(
              left: size * 0.15,
              top: size * 0.25,
              child: Icon(
                Icons.favorite,
                color: Colors.white.withOpacity(0.9),
                size: size * 0.25,
              ),
            ),
            // Lightning bolt for LE SSERAFIM
            Positioned(
              right: size * 0.15,
              bottom: size * 0.25,
              child: Icon(
                Icons.flash_on,
                color: Colors.white.withOpacity(0.9),
                size: size * 0.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
