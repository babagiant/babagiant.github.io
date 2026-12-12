void bindJavascript(JavaScript js) {
	javascript = js;
}
JavaScript javascript;

int mode = 0;
int state = 0;
int gameover_wait = 150;
boolean is_mouse_trg = false;
boolean is_mouse_pressed_pre = false;
boolean is_mobile_mode = false;
float stick_x = 0;
float stick_y = 0;
boolean pad_a_trg = false;
boolean pad_b_trg = false;
boolean mobile_start_trg = false;
PFont uiFont;
PFont asciiFont;
String[] koma_art = {
	"      __",
	"     / /__   ____    ____ ___    ____ _",
	"    / //_/  / __ \\  / __ `__ \\  / __ `/",
	"   / ,<    / /_/ / / / / / / / / /_/ /",
	"  /_/|_|   \\____/ /_/ /_/ /_/  \\__,_/"
};
CKoma koma;
int num_plate = 6;
CPlate[] plate = new CPlate[num_plate];
int num_missiles = 16;
CMissile[] missiles = new CMissile[num_missiles];
int num_effects = 32;
CEffect[] effects = new CEffect[num_effects];
int num_popups = 16;
CPopup[] popups = new CPopup[num_popups];
int popup_seq = 0;
int last_hit_ms = -10000;
int hit_combo = 0;
int hit_mult = 1;
int score = 0;
int best_score = 0;

void setMobileMode(boolean m)
{
	is_mobile_mode = m;
}

void setStickInput(float x, float y)
{
	stick_x = constrain(x, -1, 1);
	stick_y = constrain(y, -1, 1);
}

void onPadAPress()
{
	pad_a_trg = true;
	mobile_start_trg = true;
}

void onPadBPress()
{
	pad_b_trg = true;
}

void onCanvasTap()
{
	mobile_start_trg = true;
}

void reloadUiFont()
{
	uiFont = createFont("Press Start 2P", 16);
}

// setup
void setup()
{
	size(480, 480);

	frameRate(60);
	background(32);
	smooth();
	uiFont = createFont("Press Start 2P", 16);
	asciiFont = createFont("monospace", 17);
	textFont(uiFont, 16);

	koma = new CKoma(480/2, 480/2);
	float spdBase = 0.4;
	for(int i = 0; i < num_plate; i++) {
		plate[i] = new CPlate(spdBase);
		spdBase += 0.25;
	}
	for(int i = 0; i < num_missiles; i++) {
		missiles[i] = new CMissile();
	}
	for(int i = 0; i < num_effects; i++) {
		effects[i] = new CEffect();
	}
	for(int i = 0; i < num_popups; i++) {
		popups[i] = new CPopup();
	}
}

// draw
void draw() 
{
	background(32);

	// mouse trigger (left button only; right click fires missile via onPadBPress)
	boolean left_pressed = mousePressed && (mouseButton == LEFT);
	if(!is_mouse_pressed_pre && left_pressed) {
		is_mouse_trg = true;
	}
	else {
		is_mouse_trg = false;
	}
	is_mouse_pressed_pre = left_pressed;

	// koma action & change mode
	switch(mode) {
	case 0:		// start wait
		boolean start_trg = is_mobile_mode ? mobile_start_trg : is_mouse_trg;
		if(state > 10 && start_trg) {
			mode = 1;
			state = 0;
			if(javascript != null) {
				javascript.sePlayStart();
				javascript.bgmPlay();
			}
		}
		else {
			state++;
		}
		break;
	case 1:		// playing
		boolean jump_trg = is_mobile_mode ? pad_a_trg : is_mouse_trg;
		if(jump_trg == true && !koma.is_stunned()) {
			koma.jump(10);
		}
		if(pad_b_trg) {
			spawnMissile();
		}

		// koma moving
		if(is_mobile_mode) {
			if(!koma.is_stunned()) {
				float mag = sqrt(stick_x * stick_x + stick_y * stick_y);
				if(mag > 0.12) {
					float inX = stick_x;
					float inY = stick_y;
					float kx = koma.getx();
					float ky = koma.gety();
					float outerEdge = 6;
					float softZone = 76;
					if(inX < 0 && kx < softZone) {
						float t = constrain((kx - outerEdge) / (softZone - outerEdge), 0, 1);
						inX *= t * t;
					}
					else if(inX > 0 && kx > 480 - softZone) {
						float t = constrain(((480 - outerEdge) - kx) / (softZone - outerEdge), 0, 1);
						inX *= t * t;
					}
					if(inY < 0 && ky < softZone) {
						float t = constrain((ky - outerEdge) / (softZone - outerEdge), 0, 1);
						inY *= t * t;
					}
					else if(inY > 0 && ky > 480 - softZone) {
						float t = constrain(((480 - outerEdge) - ky) / (softZone - outerEdge), 0, 1);
						inY *= t * t;
					}
					koma.addvx(inX * 0.10);
					koma.addvy(inY * 0.10);
				}
			}
		}
		else {
			if(!koma.is_stunned()) {
				float diffx = mouseX - koma.getx();
				float diffy = mouseY - koma.gety();
				float diffmin = 16;
				if(abs(diffx) > diffmin) {
					float addvx = 0.08;
					if(diffx < 0) {
						addvx *= -1;
					}
					koma.addvx(addvx);
				}
				if(abs(diffy) > diffmin) {
					float addvy = 0.08;
					if(diffy < 0) {
						addvy *= -1;
					}
					koma.addvy(addvy);
				}
			}
		}
		koma.advance();
		updateMissiles();
		updateEffectsAndPopups();
		break;
	case 2:		// game over
		koma.advance();
		updateMissiles();
		updateEffectsAndPopups();
		if(state > gameover_wait + 60 * 3) {
			mode = 0;
			state = 0;
			koma.reset(480 / 2, 480 / 2);
			for(int i = 0; i < num_plate; i++) {
				plate[i].reset();
			}
			resetMissilesAndEffects();
			if(best_score < score) {
				best_score = score;
			}
			score = 0;
		}
		else {
			if(++state == 60) {
				if(javascript != null) {
					javascript.sePlayGameover();
				}
			}
		}
		break;
	}
	pad_a_trg = false;
	pad_b_trg = false;
	mobile_start_trg = false;

	// boards
	switch(mode) {
	case 1:
		boolean is_on_plate = koma.getz() != 0 ? true : false;
		float kx = koma.getx();
		float ky = koma.gety();
		for(int i = 0; i < num_plate; i++) {
			plate[i].advance();
			if(!is_on_plate) {
				if(plate[i].is_ptin(kx, ky)){
					is_on_plate = true;
				}
			}
		}

		if(!koma.is_falled()) {
			if(is_on_plate) {
				score++;
				if(koma.is_just_landing()) {
					if(javascript != null) {
						float norm = constrain(koma.get_landing_speed() / 10.0, 0.1, 1.0);
						float vol = pow(norm, 1.3);
						javascript.sePlayLanding(vol, kx);
					}
				}
			}
			else {
				koma.fall();
				mode = 2;
				state = 0;
			}
		}
		break;
	case 2:
		for(int i = 0; i < num_plate; i++) {
			plate[i].advance();
		}
		break;
	}

	// draw
	for(int i = 0; i < num_plate; i++) {
		plate[i].drawBack();
		plate[i].draw();
	}
	for(int i = 0; i < num_missiles; i++) {
		if(missiles[i].m_active) {
			missiles[i].draw();
		}
	}
	koma.draw();
	for(int i = 0; i < num_effects; i++) {
		if(effects[i].m_active) {
			effects[i].draw();
		}
	}
	switch(mode) {
	case 2:
		int alpha = (state - gameover_wait) * 4;
		if(alpha < 0) {
			alpha = 0;
		}
		else if(alpha > 255) {
			alpha = 255;
		}
		fill(0, alpha);
		rectMode(CORNERS);
		rect(0, 0, 480, 480);
		break;
	}
	drawPopups();

	// print score
	textFont(uiFont, 16);
	textAlign(LEFT);
	printText("Score", 12, 28, false);
	printText(str(score), 192, 28, false);

	switch(mode) {
	case 0:
		printText("High Score", 12, 54, false);
		printText(str(best_score), 192, 54, false);
		drawKomaAscii(104);
		if(boolean(state & 0x40)) {
			printText(is_mobile_mode ? "Press A to Start" : "Click to Start", 240, 340, true);
		}
		drawControlsHint();
		break;
	case 2:
		if(boolean(state & 0x20)) {
			printText("GAME OVER!!!", 240, 248, true);
		}
		break;
	}
}


void drawKomaAscii(int startY)
{
	textFont(asciiFont, 17);
	textAlign(LEFT);
	int artX = int((480 - textWidth(koma_art[1])) / 2);
	int lineH = 18;
	for(int i = 0; i < koma_art.length; i++) {
		int y = startY + i * lineH;
		fill(24, 24, 24);
		text(koma_art[i], artX + 2, y + 2);
		if(i < 3) {
			fill(130, 245, 215);
		}
		else {
			fill(255, 155, 180);
		}
		text(koma_art[i], artX, y);
	}
	textFont(uiFont, 16);
}


void printText(String c, int x, int y, boolean centered)
{
	if(javascript != null) {
		javascript.drawCrispText(c, x, y, 16, centered);
		return;
	}
	textFont(uiFont, 16);
	textAlign(centered ? CENTER : LEFT);
	fill(32, 32, 32);
	text(c, x + 2, y + 2);
	fill(224, 224, 224);
	text(c, x, y);
	textAlign(LEFT);
}

void printHintLine(String c, int x, int y)
{
	if(javascript != null) {
		javascript.drawCrispText(c, x, y, 16, true, 190, 204, 214);
		return;
	}
	textFont(uiFont, 16);
	textAlign(CENTER);
	fill(32, 32, 32);
	text(c, x + 2, y + 2);
	fill(190, 204, 214);
	text(c, x, y);
	textAlign(LEFT);
}

void drawControlsHint()
{
	if(is_mobile_mode) {
		printHintLine("STICK : MOVE   ", 240, 388);
		printHintLine("    A : JUMP   ", 240, 416);
		printHintLine("    B : MISSILE", 240, 444);
	}
	else {
		printHintLine("  MOUSE : MOVE   ", 240, 388);
		printHintLine("L-CLICK : JUMP   ", 240, 416);
		printHintLine("R-CLICK : MISSILE", 240, 444);
	}
}

void spawnMissile()
{
	for(int i = 0; i < num_missiles; i++) {
		if(!missiles[i].m_active) {
			missiles[i].spawn(koma.getx(), koma.gety());
			if(javascript != null) {
				javascript.sePlayMissile(missiles[i].m_x);
			}
			return;
		}
	}
}

void spawnEffect(float x, float y)
{
	for(int i = 0; i < num_effects; i++) {
		if(!effects[i].m_active) {
			effects[i].spawn(x, y);
			return;
		}
	}
}

void spawnPopup(float x, float y, String txt, boolean isCombo)
{
	int slot = -1;
	int oldestOrder = 2147483647;
	for(int i = 0; i < num_popups; i++) {
		if(!popups[i].m_active) {
			slot = i;
			break;
		}
		if(popups[i].m_order < oldestOrder) {
			oldestOrder = popups[i].m_order;
			slot = i;
		}
	}
	if(slot >= 0) {
		popup_seq++;
		popups[slot].spawn(constrain(x, 60, 420), constrain(y, 44, 460), txt, isCombo, popup_seq);
	}
}

void updateMissiles()
{
	float kx = koma.getx();
	float ky = koma.gety();
	boolean canHit = (mode == 1 && !koma.is_falled() && koma.getz() == 0);
	for(int i = 0; i < num_missiles; i++) {
		if(!missiles[i].m_active) continue;
		missiles[i].advance(kx, ky);
		if(canHit) {
			float dx = kx - missiles[i].m_x;
			float dy = ky - missiles[i].m_y;
			if(dx * dx + dy * dy <= 28 * 28) {
				float mx = missiles[i].m_x;
				float my = missiles[i].m_y;
				float dirX = cos(missiles[i].m_angle);
				float dirY = sin(missiles[i].m_angle);
				missiles[i].m_active = false;
				spawnEffect(mx, my);
				koma.knockback(dirX * 3.0, dirY * 3.0, 10);
				int now = millis();
				if(now - last_hit_ms <= 500) {
					hit_combo++;
					hit_mult *= 2;
				}
				else {
					hit_combo = 1;
					hit_mult = 1;
				}
				last_hit_ms = now;
				int pts = 100 * hit_mult;
				score += pts;
				String label = "+" + pts;
				spawnPopup(mx, my - 12, label, hit_combo >= 2);
				if(javascript != null) {
					javascript.sePlayMissileHit(hit_combo, mx);
				}
			}
		}
	}
}

void updateEffectsAndPopups()
{
	for(int i = 0; i < num_effects; i++) {
		if(effects[i].m_active) {
			effects[i].advance();
		}
	}
	for(int i = 0; i < num_popups; i++) {
		if(popups[i].m_active) {
			popups[i].advance();
		}
	}
}

void drawPopups()
{
	int[] activeIdx = new int[num_popups];
	int count = 0;
	for(int i = 0; i < num_popups; i++) {
		if(popups[i].m_active) {
			activeIdx[count++] = i;
		}
	}
	// Sort ascending by m_order so later-arriving popups draw last (highest priority on top)
	for(int i = 1; i < count; i++) {
		int key = activeIdx[i];
		int keyOrder = popups[key].m_order;
		int j = i - 1;
		while(j >= 0 && popups[activeIdx[j]].m_order > keyOrder) {
			activeIdx[j + 1] = activeIdx[j];
			j--;
		}
		activeIdx[j + 1] = key;
	}
	for(int i = 0; i < count; i++) {
		popups[activeIdx[i]].draw();
	}
}

void resetMissilesAndEffects()
{
	for(int i = 0; i < num_missiles; i++) {
		missiles[i].m_active = false;
	}
	for(int i = 0; i < num_effects; i++) {
		effects[i].m_active = false;
	}
	for(int i = 0; i < num_popups; i++) {
		popups[i].m_active = false;
	}
	hit_combo = 0;
	hit_mult = 1;
	last_hit_ms = -10000;
}

// CKoma
class CKoma {
	float m_x;
	float m_y;
	float m_vx;
	float m_vy;
	float m_rot;
	float m_z;
	float m_vz;
	float m_sc;
	boolean m_is_falled;
	boolean m_is_just_landing;
	float m_landing_speed;
	int m_jumpCnt;
	int m_stunTimer;

	CKoma(float x, float y)
	{
		reset(x, y);
	}
	void reset(float x, float y)
	{
		m_x = x;
		m_y = y;
		m_vx = m_vy = 0;
		m_rot = 0;
		m_is_falled = false;
		m_is_just_landing = false;
		m_landing_speed = 0;
		m_jumpCnt = 0;
		m_stunTimer = 0;
		m_sc = 1;
	}
	float getx() { return m_x; }
	float gety() { return m_y; }
	float getz() { return m_z; }
	void setx(float x) { m_x = x; }
	void sety(float y) { m_y = y; }
	void addx(float ofsx) { m_x += ofsx; }
	void addy(float ofsy) { m_y += ofsy; }

	float getvx() { return m_x; }
	float getvy() { return m_y; }
	void setvx(float vx) { m_vx = vx; }
	void setvy(float vy) { m_vy = vy; }
	void addvx(float ofsvx) { m_vx += ofsvx; }
	void addvy(float ofsvy) { m_vy += ofsvy; }

	void jump(float vz)
	{
		if(m_jumpCnt < 3) {
			m_vz = vz;
			m_jumpCnt++;
			if(javascript != null) {
				javascript.sePlayJump(m_x);
			}
		}
	}
	boolean is_falled() { return m_is_falled; }
	boolean is_just_landing() { return m_is_just_landing; }
	float get_landing_speed() { return m_landing_speed; }
	boolean is_stunned() { return m_stunTimer > 0; }
	void knockback(float kvx, float kvy, int stunFrames)
	{
		m_vx += kvx;
		m_vy += kvy;
		m_stunTimer = stunFrames;
	}
	void fall()
	{
		m_is_falled = true;
		if(javascript != null) {
			javascript.sePlayFalling();
		}
	}

	void advance()
	{
		m_is_just_landing = false;
		if(!m_is_falled) {
			if(m_stunTimer > 0) {
				m_stunTimer--;
			}
			if(m_z != 0 || m_vz != 0) {
				m_vx *= 0.95;
				m_vy *= 0.95;
				m_vz -= 0.3;
				m_z += m_vz;
				if(m_z <= 0) {
					m_z = 0;
					if(m_vz < -1) {
						m_is_just_landing = true;
						m_landing_speed = -m_vz;
						m_vz *= -0.5;
					}
					else {
						m_vz = 0;
						m_vx *= 0.3;
						m_vy *= 0.3;
					}
				}
			}
			else {
				m_vx *= 0.98;
				m_vy *= 0.98;
				m_jumpCnt = 0;
			}
			m_x += m_vx;
			m_y += m_vy;
			m_sc = 1 + m_z / (96 + m_z / 4);
		}
		else {
			m_sc -= 0.12;
		}
		m_rot -= 0.22;
	}

	void draw()
	{
		if(m_sc < 0.01) return;
		stroke(48);
		float r;

		if(m_sc >= 1) {
			fill(32, 32, 32);
			r = 46 + 20 * (1 - m_sc);
			if(r < 6) r = 6;
			ellipse(m_x + (m_sc - 0.9) * 48, m_y + (m_sc - 0.9) * 48, r, r);
		}

		if(m_stunTimer > 0 && boolean(m_stunTimer & 2)) {
			fill(255, 236, 196);
		}
		else {
			fill(255, 192, 192);
		}
		r = 48 * m_sc;
		ellipse(m_x, m_y, r, r);

		fill(160, 160, 160);
		r = 4 * m_sc;
		ellipse(m_x, m_y, r, r);

		fill(192, 256, 192);
		float ofsx = sin(m_rot) * 18 * m_sc;
		float ofsy = cos(m_rot) * 18 * m_sc;
		r = 4 * m_sc;
		ellipse(m_x + ofsx, m_y + ofsy, r, r);
		ellipse(m_x - ofsx, m_y - ofsy, r, r);
		ellipse(m_x + ofsy, m_y - ofsx, r, r);
		ellipse(m_x - ofsy, m_y + ofsx, r, r);
	}
}

// CPlate
class CPlate {
	float m_cx;
	float m_cy;
	float m_w;
	float m_h;
	color m_col;
	float m_vx;
	float m_vy;
	int m_mode;
	float m_spdBase;

	CPlate(float spdBase)
	{
		m_spdBase = spdBase;
		reset();
	}

	void reset()
	{

		setup_random(64);
		m_mode = 0;
	}

	void setup_random(int r)
	{
		float rot = random(PI*2);
		float x = sin(rot) * r + 480 / 2;
		float y = cos(rot) * r + 480 / 2;
		m_cx = x;
		m_cy = y;
		m_w = 128 + random(288);
		m_h = 128 + random(288);
		colorMode(HSB, 360, 100, 100);
		m_col = color(random(360), 62 + random(28), 58 + random(28));
		colorMode(RGB, 255);
		float spd1 = m_spdBase + random(0.25);
		float spd2 = random(0.25);
		m_vx = -sin(rot) * (spd1 + spd2);
		spd2 = random(0.25);
		m_vy = -cos(rot) * (spd1 + spd2);
	}

	boolean is_inscreen()
	{
		float hw = m_w / 2;
		float hh = m_h / 2;
		float x1 = m_cx - hw;
		float y1 = m_cy - hh;
		float x2 = x1 + m_w;
		float y2 = y1 + m_h;
		if(x2 < 0) {
			return false;
		}
		if(x1 > 480) {
			return false;
		}
		if(y2 < 0) {
			return false;
		}
		if(y1 > 480) {
			return false;
		}
		return true;
	}

	boolean is_ptin(float x, float y)
	{
		float hw = m_w / 2;
		float hh = m_h / 2;
		float x1 = m_cx - hw;
		float y1 = m_cy - hh;
		float x2 = x1 + m_w;
		float y2 = y1 + m_h;
		if(x1 < x && x < x2) {
			if(y1 < y && y < y2) {
				return true;
			}
		}
		return false;
	}

	void advance()
	{
		m_cx += m_vx;
		m_cy += m_vy;
		switch(m_mode) {
		case 0:
			if(is_inscreen() == true) {
				m_mode = 1;
			}
			break;
		case 1:
			if(is_inscreen() == false) {
				setup_random(576);
				m_mode = 0;
			}
			break;
		}
	}

	void draw()
	{
		stroke(48);
		rectMode(CENTER);
		fill(m_col);
		rect(m_cx, m_cy, m_w, m_h);
	}

	void drawBack()
	{
		noStroke();
		rectMode(CENTER);
		fill(48, 48, 48);
		rect(m_cx+1, m_cy+1, m_w, m_h);
	}
}

// CMissile (pooled)
class CMissile {
	boolean m_active;
	float m_x;
	float m_y;
	float m_angle;
	float m_spd;
	float m_maxSpd;
	int m_age;

	CMissile()
	{
		m_active = false;
	}

	void spawn(float targetX, float targetY)
	{
		float spawnAng = random(TWO_PI);
		float dist = 285;
		m_x = 240 + cos(spawnAng) * dist;
		m_y = 240 + sin(spawnAng) * dist;
		m_angle = atan2(targetY - m_y, targetX - m_x);
		m_spd = 0.125;
		m_maxSpd = 8.0;
		m_age = 0;
		m_active = true;
	}

	void advance(float targetX, float targetY)
	{
		if(!m_active) return;
		m_age++;
		if(m_spd < m_maxSpd) {
			m_spd += 0.062;
			if(m_spd > m_maxSpd) m_spd = m_maxSpd;
		}
		// Slight homing toward koma
		if(mode == 1) {
			float desired = atan2(targetY - m_y, targetX - m_x);
			float diff = desired - m_angle;
			while(diff > PI) diff -= TWO_PI;
			while(diff < -PI) diff += TWO_PI;
			float maxTurn = 0.022;
			if(diff > maxTurn) diff = maxTurn;
			else if(diff < -maxTurn) diff = -maxTurn;
			m_angle += diff;
		}
		m_x += cos(m_angle) * m_spd;
		m_y += sin(m_angle) * m_spd;

		if(m_age > 120 && (m_x < -90 || m_x > 570 || m_y < -90 || m_y > 570)) {
			m_active = false;
		}
	}

	void draw()
	{
		if(!m_active) return;
		// World-space drop shadow (bottom-right offset matching CKoma's light direction)
		pushMatrix();
		translate(m_x + 11, m_y + 11);
		rotate(m_angle);
		noStroke();
		fill(32, 32, 32, 175);
		rectMode(CENTER);
		rect(-1, 0, 16, 7);
		triangle(7, -4, 7, 4, 15, 0);
		triangle(-9, -3, -4, -3, -10, -8);
		triangle(-9, 3, -4, 3, -10, 8);
		popMatrix();

		pushMatrix();
		translate(m_x, m_y);
		rotate(m_angle);
		// Exhaust flame
		noStroke();
		rectMode(CENTER);
		float flameLen = 6 + (m_age % 3) * 3;
		fill(255, 190, 60);
		triangle(-9, -3, -9, 3, -9 - flameLen, 0);
		fill(255, 95, 45);
		triangle(-9, -2, -9, 2, -9 - flameLen * 0.65, 0);
		// Fins
		fill(210, 65, 90);
		triangle(-9, -3, -4, -3, -10, -8);
		triangle(-9, 3, -4, 3, -10, 8);
		// Body
		stroke(36);
		fill(235, 240, 248);
		rect(-1, 0, 16, 7);
		// Nose cone
		fill(255, 75, 105);
		triangle(7, -4, 7, 4, 15, 0);
		popMatrix();
	}
}

// CEffect (pooled explosion burst)
class CEffect {
	boolean m_active;
	float m_x;
	float m_y;
	int m_age;
	int m_maxAge;
	float[] m_px = new float[8];
	float[] m_py = new float[8];
	float[] m_pvx = new float[8];
	float[] m_pvy = new float[8];

	CEffect()
	{
		m_active = false;
	}

	void spawn(float x, float y)
	{
		m_x = x;
		m_y = y;
		m_age = 0;
		m_maxAge = 22;
		for(int i = 0; i < 8; i++) {
			float a = (TWO_PI / 8.0) * i + random(-0.25, 0.25);
			float s = 2.0 + random(3.2);
			m_px[i] = x;
			m_py[i] = y;
			m_pvx[i] = cos(a) * s;
			m_pvy[i] = sin(a) * s;
		}
		m_active = true;
	}

	void advance()
	{
		if(!m_active) return;
		m_age++;
		for(int i = 0; i < 8; i++) {
			m_px[i] += m_pvx[i];
			m_py[i] += m_pvy[i];
			m_pvx[i] *= 0.90;
			m_pvy[i] *= 0.90;
		}
		if(m_age >= m_maxAge) {
			m_active = false;
		}
	}

	void draw()
	{
		if(!m_active) return;
		float ratio = 1.0 - float(m_age) / float(m_maxAge);
		int alpha = int(ratio * 255);
		noFill();
		stroke(255, 220, 110, alpha);
		float ringR = 14 + m_age * 2.4;
		ellipse(m_x, m_y, ringR, ringR);

		noStroke();
		rectMode(CENTER);
		float sz = max(2, 7 * ratio);
		for(int i = 0; i < 8; i++) {
			if((i & 1) == 0) {
				fill(255, 110, 130, alpha);
			}
			else {
				fill(255, 235, 120, alpha);
			}
			rect(m_px[i], m_py[i], sz, sz);
		}
		stroke(48);
	}
}

// CPopup (pooled score popup, newer = higher priority)
class CPopup {
	boolean m_active;
	float m_x;
	float m_y;
	String m_text;
	boolean m_isCombo;
	int m_age;
	int m_maxAge;
	int m_order;

	CPopup()
	{
		m_active = false;
	}

	void spawn(float x, float y, String txt, boolean isCombo, int order)
	{
		m_x = x;
		m_y = y;
		m_text = txt;
		m_isCombo = isCombo;
		m_age = 0;
		m_maxAge = 44;
		m_order = order;
		m_active = true;
	}

	void advance()
	{
		if(!m_active) return;
		m_age++;
		float vy = max(0.35, 1.35 * (1.0 - float(m_age) / float(m_maxAge)));
		m_y -= vy;
		if(m_age >= m_maxAge) {
			m_active = false;
		}
	}

	void draw()
	{
		if(!m_active) return;
		int r = m_isCombo ? 255 : 255;
		int g = m_isCombo ? 120 : 230;
		int b = m_isCombo ? 210 : 90;
		if(javascript != null) {
			javascript.drawCrispText(m_text, int(m_x), int(m_y), 16, true, r, g, b);
		}
		else {
			textFont(uiFont, 16);
			textAlign(CENTER);
			fill(32, 32, 32);
			text(m_text, int(m_x) + 2, int(m_y) + 2);
			fill(r, g, b);
			text(m_text, int(m_x), int(m_y));
			textAlign(LEFT);
		}
	}
}


