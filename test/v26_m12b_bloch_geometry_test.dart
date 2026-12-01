// v2.6 M12B (M12A-D03): the drawn Bloch sphere must be a right-handed,
// physically correct picture of Bloch space.
//
// Conventions under test (documented on BlochProjection):
// * Bloch space: +X = |+⟩, +Y = |+i⟩, +Z = |0⟩, X × Y = Z.
// * View frame (right, up, toward-the-viewer) is right-handed.
// * Canvas pixels grow right and DOWN, so screen-up = −dy.
// * depth ≥ 0 is the near hemisphere (drawn bright).
//
// The scientific checks below use the simulator's own gate matrices
// (BlochState.applyGate), independently of the drawing code.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quantumquiz/models/bloch_explorer_model.dart';
import 'package:quantumquiz/models/selected_gate_type.dart';
import 'package:quantumquiz/widgets/bloch_sphere_panel.dart';

typedef V3 = (double, double, double);

double _dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
V3 _cross(V3 a, V3 b) => (
      a.$2 * b.$3 - a.$3 * b.$2,
      a.$3 * b.$1 - a.$1 * b.$3,
      a.$1 * b.$2 - a.$2 * b.$1,
    );

const _size = Size(400, 400);

/// Screen position in a y-up frame relative to the sphere's centre.
Offset _screenUp(BlochProjection p, V3 v) {
  final o = p.project(v.$1, v.$2, v.$3) - p.center;
  return Offset(o.dx, -o.dy);
}

double _cross2(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

const _cameras = [
  BlochCamera(), // native default and the composer inspector
  BlochCamera(zoom: 1.05), // web Bloch workspace default
  BlochCamera(yaw: 0, pitch: 0),
  BlochCamera(yaw: 1.3, pitch: -.8),
  BlochCamera(yaw: -2.9, pitch: 1.25),
  BlochCamera(yaw: 3.7, pitch: -1.25),
];

void main() {
  group('projection frame', () {
    for (final camera in _cameras) {
      test('is orthonormal and right-handed at yaw ${camera.yaw}, '
          'pitch ${camera.pitch}', () {
        final f = BlochProjection(size: _size, camera: camera).frame;
        for (final a in [f.right, f.up, f.toward]) {
          expect(_dot(a, a), closeTo(1, 1e-12));
        }
        expect(_dot(f.right, f.up), closeTo(0, 1e-12));
        expect(_dot(f.right, f.toward), closeTo(0, 1e-12));
        expect(_dot(f.up, f.toward), closeTo(0, 1e-12));
        // right × up = toward: a mirror image would give −toward.
        final c = _cross(f.right, f.up);
        expect(c.$1, closeTo(f.toward.$1, 1e-12));
        expect(c.$2, closeTo(f.toward.$2, 1e-12));
        expect(c.$3, closeTo(f.toward.$3, 1e-12));
      });

      test('projected axes keep X × Y = Z on screen at yaw ${camera.yaw}', () {
        final p = BlochProjection(size: _size, camera: camera);
        List<double> v(V3 w) {
          final r = p.projectWithDepth(w.$1, w.$2, w.$3);
          final o = r.point - p.center;
          return [o.dx / p.radius, -o.dy / p.radius, r.depth];
        }

        final ex = v((1, 0, 0)), ey = v((0, 1, 0)), ez = v((0, 0, 1));
        final det = ex[0] * (ey[1] * ez[2] - ey[2] * ez[1]) -
            ex[1] * (ey[0] * ez[2] - ey[2] * ez[0]) +
            ex[2] * (ey[0] * ez[1] - ey[1] * ez[0]);
        expect(det, closeTo(1, 1e-9));
      });
    }
  });

  test('default camera shows the textbook view', () {
    final p = BlochProjection(size: _size, camera: const BlochCamera());
    final x = p.projectWithDepth(1, 0, 0);
    final y = p.projectWithDepth(0, 1, 0);
    final z = p.projectWithDepth(0, 0, 1);
    // +X toward the viewer, lower left; +Y to the right; |0⟩ at the top.
    expect(x.depth, greaterThan(0));
    expect(x.point.dx, lessThan(p.center.dx));
    expect(x.point.dy, greaterThan(p.center.dy));
    expect(y.point.dx, greaterThan(p.center.dx + p.radius * .7));
    expect(z.point.dy, lessThan(p.center.dy - p.radius * .9));
    // The camera is above the equator: the top tilts toward the viewer.
    expect(z.depth, greaterThan(0));
    expect(p.projectWithDepth(0, 0, -1).depth, lessThan(0));
  });

  group('canonical transformations (simulator matrices)', () {
    V3 vec(BlochState s) => (s.x, s.y, s.z);
    void expectAt(BlochState s, V3 expected) {
      expect(s.x, closeTo(expected.$1, 1e-9));
      expect(s.y, closeTo(expected.$2, 1e-9));
      expect(s.z, closeTo(expected.$3, 1e-9));
    }

    test('H|0⟩ = |+⟩ and S|+⟩ = |+i⟩', () {
      final plus = BlochState.zero.applyGate(SelectedGateType.hadamard);
      expectAt(plus, (1, 0, 0));
      expectAt(plus.applyGate(SelectedGateType.s), (0, 1, 0));
    });

    // (gate, start, end, axis): Rz(π/2)|+⟩: +X → +Y; Rx(π/2)|0⟩: +Z → −Y;
    // Ry(π/2)|0⟩: +Z → +X. Each is a positive right-hand rotation.
    final cases = <(SelectedGateType, BlochState, V3, V3)>[
      (
        SelectedGateType.rz,
        BlochState.zero.applyGate(SelectedGateType.hadamard),
        (0, 1, 0),
        (0, 0, 1)
      ),
      (SelectedGateType.rx, BlochState.zero, (0, -1, 0), (1, 0, 0)),
      (SelectedGateType.ry, BlochState.zero, (1, 0, 0), (0, 1, 0)),
    ];
    for (final (gate, start, end, axis) in cases) {
      test('${gate.name}(π/2) follows the right-hand rule on screen', () {
        final after = start.applyGate(gate, angle: math.pi / 2);
        expectAt(after, end);
        // The drawn trajectory agrees with the matrix.
        final rotation = blochRotationFor(gate, angle: math.pi / 2)!;
        final drawnEnd = rotation.apply(vec(start));
        expect(drawnEnd.$1, closeTo(end.$1, 1e-9));
        expect(drawnEnd.$2, closeTo(end.$2, 1e-9));
        expect(drawnEnd.$3, closeTo(end.$3, 1e-9));
        // Right-hand rule as seen by the viewer: counter-clockwise on screen
        // when the camera is on the +axis side, clockwise from the −axis
        // side. Checked along the whole drawn quarter turn.
        for (final camera in _cameras) {
          final p = BlochProjection(size: _size, camera: camera);
          final facing = _dot(p.frame.toward, axis);
          if (facing.abs() < .15) continue; // axis nearly in the screen
          final centre = _screenUp(p, (0, 0, 0));
          for (var i = 0; i < 8; i++) {
            final a = _screenUp(p, rotation.apply(vec(start), i / 8)) - centre;
            final b =
                _screenUp(p, rotation.apply(vec(start), (i + 1) / 8)) - centre;
            expect(_cross2(a, b).sign, facing.sign,
                reason: '${gate.name} seen from camera '
                    'yaw ${camera.yaw} pitch ${camera.pitch}');
          }
        }
      });
    }

    test('the textbook camera sees Rz(π/2) turn |+⟩ counter-clockwise', () {
      // Default camera is above the equator, so +Z faces the viewer.
      final p = BlochProjection(size: _size, camera: const BlochCamera());
      final from = _screenUp(p, (1, 0, 0)), to = _screenUp(p, (0, 1, 0));
      expect(_cross2(from, to), greaterThan(0));
    });
  });

  group('depth and inverse projection', () {
    test('the point facing the camera is nearest and the opposite is hidden',
        () {
      for (final camera in _cameras) {
        final p = BlochProjection(size: _size, camera: camera);
        final t = p.frame.toward;
        final near = p.projectWithDepth(t.$1, t.$2, t.$3);
        final far = p.projectWithDepth(-t.$1, -t.$2, -t.$3);
        expect(near.depth, closeTo(1, 1e-12));
        expect(far.depth, closeTo(-1, 1e-12));
        expect((near.point - p.center).distance, closeTo(0, 1e-9));
      }
    });

    test('dragging a tip to its own projection returns the same state', () {
      final rng = math.Random(12);
      for (final camera in _cameras) {
        final p = BlochProjection(size: _size, camera: camera);
        for (var i = 0; i < 200; i++) {
          final s = BlochState.fromAngles(
              theta: rng.nextDouble() * math.pi,
              phi: rng.nextDouble() * 2 * math.pi);
          final r = p.projectWithDepth(s.x, s.y, s.z);
          if (r.depth < 1e-3) continue; // the far side is not draggable
          final back = p.stateForPoint(r.point, globalPhase: 0);
          expect(back.x, closeTo(s.x, 1e-6));
          expect(back.y, closeTo(s.y, 1e-6));
          expect(back.z, closeTo(s.z, 1e-6));
        }
      }
    });

    test('a drag outside the silhouette lands on the rim', () {
      final p = BlochProjection(size: _size, camera: const BlochCamera());
      final s = p.stateForPoint(p.center + Offset(p.radius * 3, 0),
          globalPhase: 0);
      final r = p.projectWithDepth(s.x, s.y, s.z);
      expect(r.depth, closeTo(0, 1e-9));
      expect((r.point - (p.center + Offset(p.radius, 0))).distance,
          closeTo(0, 1e-6));
    });

    test('dragging preserves the global phase it is given', () {
      final p = BlochProjection(size: _size, camera: const BlochCamera());
      final s = p.stateForPoint(p.center, globalPhase: 1.25);
      expect(s.globalPhase, closeTo(1.25, 1e-12));
    });
  });

  group('orbit gesture (direct manipulation)', () {
    for (final (delta, expectRight, expectDown) in const [
      (Offset(40, 0), 1, 0),
      (Offset(-40, 0), -1, 0),
      (Offset(0, 40), 0, 1),
      (Offset(0, -40), 0, -1),
    ]) {
      test('the near surface follows a drag of $delta', () {
        const camera = BlochCamera();
        final before = BlochProjection(size: _size, camera: camera);
        final t = before.frame.toward; // the surface point under the centre
        final after = BlochProjection(
            size: _size,
            camera:
                BlochGestureResolver.orbit(camera: camera, dragDelta: delta));
        final moved = after.project(t.$1, t.$2, t.$3) - before.center;
        if (expectRight != 0) expect(moved.dx.sign, expectRight);
        if (expectDown != 0) expect(moved.dy.sign, expectDown);
      });
    }
  });
}
