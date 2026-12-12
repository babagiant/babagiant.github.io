void bindJavascript(JavaScript js) {
	javascript = js;
}
JavaScript javascript;

int mode = 0;
int state = 0;
int gameover_wait = 90;
boolean is_game_cleared = false;
boolean debug_no_fall = false;
boolean debug_force_fall_trg = false;
boolean is_mouse_trg = false;
boolean is_mouse_pressed_pre = false;
boolean is_mobile_mode = false;
boolean mode_synced = false;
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
int[] meteor_milestones = { 2000, 4000, 6000, 7000, 8000, 9000, 10000 };
int meteor_milestone_idx = 0;
float next_overdrive_meteor_sec = 4.0;
int score = 0;
int best_score = 0;

// Space & Black Hole background (lightweight pre-allocated flat arrays)
int bg_max_stars = 96;
float[] bg_star_r = new float[bg_max_stars];
float[] bg_star_a = new float[bg_max_stars];
float[] bg_star_spd = new float[bg_max_stars];
int[] bg_star_col = new int[bg_max_stars];
int[] bg_star_sz = new int[bg_max_stars];
int[] bg_pal_r = { 230, 120, 180, 255, 255 };
int[] bg_pal_g = { 238, 225, 150, 220, 155 };
int[] bg_pal_b = { 255, 255, 255, 140, 195 };
float bg_ring_rot = 0;
float bg_target_score = 10000.0;
float overdrive_time_scale = 1.0;
float overdrive_sec = 0.0;
float bg_aurora_blend = 0.0;
float bg_aurora_t = 0.0;
float bg_white_blend = 0.0;

void setDebugNoFall(boolean d)
{
	debug_no_fall = d;
}

void onDebugForceFall()
{
	if(debug_no_fall && mode == 1) {
		debug_force_fall_trg = true;
	}
}

void setOverdriveTimeScale(float s)
{
	if(s > 0.01) {
		overdrive_time_scale = s;
	}
}

void setMobileMode(boolean m)
{
	is_mobile_mode = m;
	mode_synced = true;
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
	initSpaceBg();
}

// draw
void draw() 
{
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

		// koma moving (slightly more responsive air control while jumping)
		float moveMult = koma.is_grounded() ? 1.0 : 1.18;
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
					koma.addvx(inX * 0.10 * moveMult);
					koma.addvy(inY * 0.10 * moveMult);
				}
			}
		}
		else {
			if(!koma.is_stunned()) {
				float diffx = mouseX - koma.getx();
				float diffy = mouseY - koma.gety();
				float diffmin = 16;
				if(abs(diffx) > diffmin) {
					float addvx = 0.08 * moveMult;
					if(diffx < 0) {
						addvx *= -1;
					}
					koma.addvx(addvx);
				}
				if(abs(diffy) > diffmin) {
					float addvy = 0.08 * moveMult;
					if(diffy < 0) {
						addvy *= -1;
					}
					koma.addvy(addvy);
				}
			}
		}
		koma.advance();
		if(meteor_milestone_idx < meteor_milestones.length && score >= meteor_milestones[meteor_milestone_idx]) {
			spawnMeteor();
			meteor_milestone_idx++;
		}
		if(score >= bg_target_score) {
			overdrive_sec += 1.0 / 60.0;
			if(overdrive_sec >= next_overdrive_meteor_sec * overdrive_time_scale) {
				spawnMeteor();
				next_overdrive_meteor_sec += (next_overdrive_meteor_sec >= 16.0) ? 2.0 : 4.0;
			}
		}
		updateMissiles();
		if(javascript != null) {
			javascript.setBgmHeight(koma.getz());
			javascript.setBgmMeteorActive(hasActiveMeteor());
			javascript.setBgmHighArpActive(score >= bg_target_score);
			float t16 = 16.0 * overdrive_time_scale;
			float arp2Lv = (score >= bg_target_score && overdrive_sec >= t16) ? constrain((overdrive_sec - t16) / t16, 0.0, 1.0) : 0.0;
			javascript.setBgmHighArp2Level(arp2Lv);
			javascript.setBgmMp3FadedOut(score >= bg_target_score && overdrive_sec >= 32.0 * overdrive_time_scale);
		}
		updateEffectsAndPopups();
		break;
	case 2:		// game over / game clear
		koma.advance();
		updateMissiles();
		updateEffectsAndPopups();
		if(state > gameover_wait + 130) {
			mode = 0;
			state = 0;
			is_game_cleared = false;
			overdrive_sec = 0.0;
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
			if(++state == 60 && !is_game_cleared) {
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
			if(debug_no_fall) {
				if(debug_force_fall_trg) {
					is_on_plate = false;
				}
				else {
					is_on_plate = true;
				}
			}
			debug_force_fall_trg = false;
			if(is_on_plate) {
				if(koma.is_grounded()) {
					score++;
				}
				if(koma.is_just_landing()) {
					if(javascript != null) {
						float norm = constrain(koma.get_landing_speed() / 10.0, 0.1, 1.0);
						float vol = pow(norm, 1.3);
						javascript.sePlayLanding(vol, kx);
					}
				}
			}
			else {
				float clearTime = 32.0 * overdrive_time_scale;
				if(score >= bg_target_score && overdrive_sec >= clearTime) {
					is_game_cleared = true;
					koma.fallSilent();
					if(javascript != null) {
						javascript.bgmFadeOut(2.5);
					}
				}
				else {
					is_game_cleared = false;
					koma.fall();
				}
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
	drawSpaceBg();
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
		if(is_game_cleared) {
			fill(255, 255, 255, alpha);
		}
		else {
			fill(0, alpha);
		}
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
		if(mode_synced) {
			if(boolean(state & 0x40)) {
				printText(is_mobile_mode ? "Press A to Start" : "Click to Start", 240, 340, true);
			}
			drawControlsHint();
		}
		break;
	case 2:
		if(!is_game_cleared && boolean(state & 0x20)) {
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
		printHintLine("STICK : MOVE  ", 240, 388);
		printHintLine("    A : JUMP  ", 240, 416);
		printHintLine("    B : METEOR", 240, 444);
	}
	else {
		printHintLine("  MOUSE : MOVE  ", 240, 388);
		printHintLine("L-CLICK : JUMP  ", 240, 416);
		printHintLine("R-CLICK : METEOR", 240, 444);
	}
}

boolean isClearZone()
{
	return (score >= bg_target_score && overdrive_sec >= 32.0 * overdrive_time_scale);
}

void spawnMissile()
{
	for(int i = 0; i < num_missiles; i++) {
		if(!missiles[i].m_active) {
			missiles[i].spawn(koma.getx(), koma.gety());
			if(javascript != null && !isClearZone()) {
				javascript.sePlayMissile(missiles[i].m_x);
			}
			return;
		}
	}
}

void spawnMeteor()
{
	int slot = -1;
	for(int i = 0; i < num_missiles; i++) {
		if(!missiles[i].m_active) {
			slot = i;
			break;
		}
	}
	if(slot < 0) {
		for(int i = 0; i < num_missiles; i++) {
			if(!missiles[i].m_isMeteor) {
				slot = i;
				break;
			}
		}
	}
	if(slot >= 0) {
		missiles[slot].spawnMeteor(koma.getx(), koma.gety());
		if(javascript != null && !isClearZone()) {
			javascript.sePlayMeteor(missiles[slot].m_x);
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
			float hitR = missiles[i].m_isMeteor ? 36.0 : 28.0;
			if(dx * dx + dy * dy <= hitR * hitR) {
				float mx = missiles[i].m_x;
				float my = missiles[i].m_y;
				float dirX = cos(missiles[i].m_angle);
				float dirY = sin(missiles[i].m_angle);
				boolean wasMeteor = missiles[i].m_isMeteor;
				missiles[i].m_active = false;
				spawnEffect(mx, my);
				if(wasMeteor) {
					spawnEffect(mx + random(-8, 8), my + random(-8, 8));
					koma.knockback(dirX * 5.6, dirY * 5.6, 10);
					score += 500;
					spawnPopup(mx, my - 16, "+500", true);
					if(javascript != null) {
						javascript.sePlayMeteorHit(mx);
					}
				}
				else {
					koma.knockback(dirX * 3.0, dirY * 3.0, 10);
					int now = millis();
					if(now - last_hit_ms <= 500) {
						hit_combo++;
						hit_mult = min(8, hit_mult * 2);
					}
					else {
						hit_combo = 1;
						hit_mult = 1;
					}
					last_hit_ms = now;
					int pts = 20 * hit_mult;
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

boolean hasActiveMeteor()
{
	for(int i = 0; i < num_missiles; i++) {
		if(missiles[i].m_active && missiles[i].m_isMeteor) {
			return true;
		}
	}
	return false;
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
	meteor_milestone_idx = 0;
	next_overdrive_meteor_sec = 4.0;
}

void initSpaceBg()
{
	for(int i = 0; i < bg_max_stars; i++) {
		bg_star_r[i] = 36 + random(310);
		bg_star_a[i] = random(TWO_PI);
		bg_star_spd[i] = 0.65 + random(0.95);
		bg_star_col[i] = int(random(5));
		bg_star_sz[i] = (i % 5 == 0) ? 4 : 2;
	}
}

color whitenColor(color c, float amt)
{
	if(bg_white_blend <= 0.001) return c;
	return lerpColor(c, color(246, 248, 255), bg_white_blend * amt);
}

void drawSpaceBg()
{
	// Score-driven cosmic progression (0.0 at 0 pts / title -> 1.0 at bg_target_score)
	float prog = (mode == 0) ? 0.0 : constrain(float(score) / bg_target_score, 0.0, 1.0);
	float baseR = 26.0 - prog * 14.0;
	float baseG = 26.0 - prog * 13.0;
	float baseB = 32.0 - prog * 8.0;

	float t32 = 32.0 * overdrive_time_scale;
	float rotProg = (mode != 0 && score >= bg_target_score) ? constrain(overdrive_sec / t32, 0.0, 1.0) : 0.0;

	// Smooth aurora background shift & post-32s brightening toward white
	if(mode != 0 && score >= bg_target_score) {
		if(bg_aurora_blend < 1.0) {
			bg_aurora_blend = min(1.0, bg_aurora_blend + 0.008);
		}
		bg_aurora_t += 0.0055;
		if(overdrive_sec >= t32) {
			float whiteStep = 1.0 / max(60.0, 480.0 * overdrive_time_scale);
			bg_white_blend = min(1.0, bg_white_blend + whiteStep);
		}
	}
	else {
		if(bg_aurora_blend > 0.0) {
			bg_aurora_blend = max(0.0, bg_aurora_blend - 0.015);
		}
		if(bg_white_blend > 0.0) {
			bg_white_blend = max(0.0, bg_white_blend - 0.02);
		}
	}

	float curR = baseR;
	float curG = baseG;
	float curB = baseB;
	if(bg_aurora_blend > 0.001) {
		// Smoothly cycle deep aurora hues (emerald teal -> cosmic blue -> aurora violet)
		float aR = 26.0 + 22.0 * sin(bg_aurora_t + 2.1);
		float aG = 34.0 + 20.0 * sin(bg_aurora_t);
		float aB = 54.0 + 18.0 * sin(bg_aurora_t + 4.2);
		curR = lerp(baseR, aR, bg_aurora_blend);
		curG = lerp(baseG, aG, bg_aurora_blend);
		curB = lerp(baseB, aB, bg_aurora_blend);
	}
	if(bg_white_blend > 0.001) {
		// Brighten aurora smoothly toward luminous white after 32s (scaled)
		curR = lerp(curR, 240.0, bg_white_blend);
		curG = lerp(curG, 244.0, bg_white_blend);
		curB = lerp(curB, 252.0, bg_white_blend);
	}
	int bgR = int(curR);
	int bgG = int(curG);
	int bgB = int(curB);
	background(bgR, bgG, bgB);

	int activeStars = 20 + int(prog * (bg_max_stars - 20));
	float bhR = 20.0 + prog * 14.0;
	// Rotation smoothly accelerates up to 4x over 32s (scaled)
	float rotMult = 1.0 + 3.0 * rotProg;
	float pullBase = 0.06 + prog * 0.80;
	float swirlBase = (0.0005 + prog * 0.0095) * rotMult;

	noStroke();
	rectMode(CORNER);

	for(int i = 0; i < activeStars; i++) {
		float r = bg_star_r[i];
		float a = bg_star_a[i];
		float grav = 1.0 + 95.0 / (r + 24.0);
		r -= pullBase * bg_star_spd[i] * grav;
		a += swirlBase * bg_star_spd[i] * grav;

		if(r <= bhR) {
			r = 250.0 + random(95.0);
			a = random(TWO_PI);
		}
		bg_star_r[i] = r;
		bg_star_a[i] = a;

		float ca = cos(a);
		float sa = sin(a);
		float sx = 240.0 + ca * r;
		float sy = 240.0 + sa * r;
		if(sx < -4 || sx > 484 || sy < -4 || sy > 484) continue;

		// Snap to 2px pixel grid for crisp retro feel
		int px = int(sx / 2.0) * 2;
		int py = int(sy / 2.0) * 2;
		int sz = bg_star_sz[i];

		// Subtle twinkle on outer stars, dim right as they cross the event horizon
		int starAlpha = 140 + int(prog * 100);
		if(((frameCount + i * 7) & 31) < 3) {
			starAlpha = 255;
		}
		if(r < bhR + 28.0) {
			starAlpha = int(starAlpha * constrain((r - bhR) / 28.0, 0.25, 1.0));
		}

		int ci = bg_star_col[i];
		int cr = bg_pal_r[ci];
		int cg = bg_pal_g[ci];
		int cb = bg_pal_b[ci];
		fill(cr, cg, cb, starAlpha);
		rect(px, py, sz, sz);

		// Short 2px gravitational streak as star accelerates near black hole
		if(r < bhR + 70.0) {
			int tx = int((sx + ca * 4.0) / 2.0) * 2;
			int ty = int((sy + sa * 4.0) / 2.0) * 2;
			fill(cr, cg, cb, starAlpha / 2);
			rect(tx, ty, 2, 2);
		}
	}

	// Central black hole & pixelated accretion ring
	bg_ring_rot += (0.003 + prog * 0.037) * rotMult;
	int ringDots = 12 + int(prog * 8);
	for(int i = 0; i < ringDots; i++) {
		float ra = bg_ring_rot + (TWO_PI / float(ringDots)) * i;
		float rr = bhR + 3.0 + ((i & 1) * 4.0);
		int rx = int((240.0 + cos(ra) * rr) / 2.0) * 2;
		int ry = int((240.0 + sin(ra) * rr) / 2.0) * 2;
		if((i & 1) == 0) {
			fill(110 + int(prog * 70), 85 + int(prog * 80), 210, 100 + int(prog * 100));
		}
		else {
			fill(90 + int(prog * 60), 200, 235, 80 + int(prog * 100));
		}
		rect(rx, ry, 2, 2);
	}

	// Event horizon void (same dark tone as surrounding space, no outline)
	noStroke();
	fill(bgR, bgG, bgB);
	ellipse(240, 240, bhR * 2.0, bhR * 2.0);
	stroke(48);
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
	boolean is_grounded() { return (m_z == 0 && m_vz == 0); }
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
	void fallSilent()
	{
		m_is_falled = true;
	}

	void advance()
	{
		m_is_just_landing = false;
		if(!m_is_falled) {
			if(m_stunTimer > 0) {
				m_stunTimer--;
			}
			if(m_z != 0 || m_vz != 0) {
				m_vx *= 0.959;
				m_vy *= 0.959;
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

			// Soft cushion boundary so koma decelerates smoothly and never disappears off-screen
			float softMin = 26.0;
			float softMax = 480.0 - 26.0;
			float hardMin = 6.0;
			float hardMax = 480.0 - 6.0;
			float cushionSpan = softMin - hardMin;
			if(m_x < softMin) {
				float d = constrain((softMin - m_x) / cushionSpan, 0.0, 1.0);
				if(m_vx < 0) m_vx *= (1.0 - 0.18 * d);
				m_vx += 0.14 * d * d;
				if(m_x < hardMin) {
					m_x = hardMin;
					if(m_vx < 0) m_vx *= -0.22;
				}
			}
			else if(m_x > softMax) {
				float d = constrain((m_x - softMax) / cushionSpan, 0.0, 1.0);
				if(m_vx > 0) m_vx *= (1.0 - 0.18 * d);
				m_vx -= 0.14 * d * d;
				if(m_x > hardMax) {
					m_x = hardMax;
					if(m_vx > 0) m_vx *= -0.22;
				}
			}
			if(m_y < softMin) {
				float d = constrain((softMin - m_y) / cushionSpan, 0.0, 1.0);
				if(m_vy < 0) m_vy *= (1.0 - 0.18 * d);
				m_vy += 0.14 * d * d;
				if(m_y < hardMin) {
					m_y = hardMin;
					if(m_vy < 0) m_vy *= -0.22;
				}
			}
			else if(m_y > softMax) {
				float d = constrain((m_y - softMax) / cushionSpan, 0.0, 1.0);
				if(m_vy > 0) m_vy *= (1.0 - 0.18 * d);
				m_vy -= 0.14 * d * d;
				if(m_y > hardMax) {
					m_y = hardMax;
					if(m_vy > 0) m_vy *= -0.22;
				}
			}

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
			if(bg_white_blend > 0.001) {
				stroke(whitenColor(color(48), 0.78));
				fill(whitenColor(color(32, 32, 32), 0.82));
			}
			else {
				stroke(48);
				fill(32, 32, 32);
			}
			r = 46 + 20 * (1 - m_sc);
			if(r < 6) r = 6;
			ellipse(m_x + (m_sc - 0.9) * 48, m_y + (m_sc - 0.9) * 48, r, r);
		}
		stroke(48);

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
		float spdScale = 1.0;
		if(mode != 0 && score >= bg_target_score) {
			spdScale = (overdrive_sec >= 16.0 * overdrive_time_scale) ? 1.5 : 1.25;
		}
		float spd1 = (m_spdBase + random(0.25)) * spdScale;
		float spd2 = random(0.25) * spdScale;
		m_vx = -sin(rot) * (spd1 + spd2);
		spd2 = random(0.25) * spdScale;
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
		rectMode(CENTER);
		if(bg_white_blend > 0.001) {
			stroke(lerpColor(color(48), color(190, 196, 210), bg_white_blend));
			fill(lerpColor(m_col, color(246, 248, 255), bg_white_blend * 0.78));
		}
		else {
			stroke(48);
			fill(m_col);
		}
		rect(m_cx, m_cy, m_w, m_h);
	}

	void drawBack()
	{
		noStroke();
		rectMode(CENTER);
		if(bg_white_blend > 0.001) {
			int sh = int(lerp(48.0, 178.0, bg_white_blend));
			fill(sh, sh, sh + 8);
		}
		else {
			fill(48, 48, 48);
		}
		rect(m_cx+1, m_cy+1, m_w, m_h);
	}
}

// CMissile (pooled, supports normal missile and 3000pt heavy shooting-star meteor)
class CMissile {
	boolean m_active;
	boolean m_isMeteor;
	float m_x;
	float m_y;
	float m_angle;
	float m_spd;
	float m_maxSpd;
	int m_age;
	int m_pMax = 18;
	float[] m_px = new float[18];
	float[] m_py = new float[18];
	float[] m_pvx = new float[18];
	float[] m_pvy = new float[18];
	int[] m_page = new int[18];
	int[] m_plife = new int[18];
	int m_pCursor;

	CMissile()
	{
		m_active = false;
		m_isMeteor = false;
		m_pCursor = 0;
	}

	void spawn(float targetX, float targetY)
	{
		m_isMeteor = false;
		m_pCursor = 0;
		float spawnAng = random(TWO_PI);
		float dist = 285;
		m_x = 240 + cos(spawnAng) * dist;
		m_y = 240 + sin(spawnAng) * dist;
		m_angle = atan2(targetY - m_y, targetX - m_x);
		m_spd = 0.125;
		m_maxSpd = 8.0;
		m_age = 0;
		m_active = true;
		for(int i = 0; i < m_pMax; i++) {
			m_plife[i] = 0;
			m_page[i] = 0;
		}
	}

	void spawnMeteor(float targetX, float targetY)
	{
		m_isMeteor = true;
		m_pCursor = 0;
		float spawnAng = random(TWO_PI);
		float dist = 256;
		m_x = 240 + cos(spawnAng) * dist;
		m_y = 240 + sin(spawnAng) * dist;
		m_angle = atan2(targetY - m_y, targetX - m_x);
		m_spd = 0.22;
		m_maxSpd = 3.8;
		m_age = 0;
		m_active = true;
		for(int i = 0; i < m_pMax; i++) {
			m_plife[i] = 0;
			m_page[i] = 0;
		}
	}

	void advance(float targetX, float targetY)
	{
		if(!m_active) return;
		m_age++;
		if(m_isMeteor) {
			// Long wind-up charge (~0.9s), then gentle heavy acceleration
			if(m_age >= 55 && m_spd < m_maxSpd) {
				m_spd += 0.022;
				if(m_spd > m_maxSpd) m_spd = m_maxSpd;
			}
			if(mode == 1) {
				float desired = atan2(targetY - m_y, targetX - m_x);
				float diff = desired - m_angle;
				while(diff > PI) diff -= TWO_PI;
				while(diff < -PI) diff += TWO_PI;
				float maxTurn = (m_age < 55) ? 0.030 : 0.014;
				if(diff > maxTurn) diff = maxTurn;
				else if(diff < -maxTurn) diff = -maxTurn;
				m_angle += diff;
			}
			// Update backward stardust dot particles
			for(int i = 0; i < m_pMax; i++) {
				if(m_plife[i] > 0) {
					m_px[i] += m_pvx[i];
					m_py[i] += m_pvy[i];
					m_pvx[i] *= 0.96;
					m_pvy[i] *= 0.96;
					m_page[i]++;
					if(m_page[i] >= m_plife[i]) {
						m_plife[i] = 0;
					}
				}
			}
			// Emit 1 dot particle trailing behind the brush tip
			float backAng = m_angle + PI + random(-0.42, 0.42);
			float pSpd = 0.9 + random(1.8);
			float ca = cos(m_angle);
			float sa = sin(m_angle);
			int idx = m_pCursor;
			m_pCursor = (m_pCursor + 1) % m_pMax;
			m_px[idx] = m_x - ca * random(6, 18) + random(-4, 4);
			m_py[idx] = m_y - sa * random(6, 18) + random(-4, 4);
			m_pvx[idx] = cos(backAng) * pSpd;
			m_pvy[idx] = sin(backAng) * pSpd;
			m_page[idx] = 0;
			m_plife[idx] = 18 + int(random(16));
		}
		else {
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
			// Update small red shooting-star dot particles
			for(int i = 0; i < m_pMax; i++) {
				if(m_plife[i] > 0) {
					m_px[i] += m_pvx[i];
					m_py[i] += m_pvy[i];
					m_pvx[i] *= 0.94;
					m_pvy[i] *= 0.94;
					m_page[i]++;
					if(m_page[i] >= m_plife[i]) {
						m_plife[i] = 0;
					}
				}
			}
			if((m_age & 1) == 0) {
				float backAng = m_angle + PI + random(-0.35, 0.35);
				float pSpd = 0.6 + random(1.2);
				float ca = cos(m_angle);
				float sa = sin(m_angle);
				int idx = m_pCursor;
				m_pCursor = (m_pCursor + 1) % m_pMax;
				m_px[idx] = m_x - ca * random(4, 10) + random(-2, 2);
				m_py[idx] = m_y - sa * random(4, 10) + random(-2, 2);
				m_pvx[idx] = cos(backAng) * pSpd;
				m_pvy[idx] = sin(backAng) * pSpd;
				m_page[idx] = 0;
				m_plife[idx] = 10 + int(random(10));
			}
		}
		m_x += cos(m_angle) * m_spd;
		m_y += sin(m_angle) * m_spd;

		int despawnAge = m_isMeteor ? 260 : 120;
		if(m_age > despawnAge && (m_x < -100 || m_x > 580 || m_y < -100 || m_y > 580)) {
			m_active = false;
		}
	}

	void draw()
	{
		if(!m_active) return;
		if(m_isMeteor) {
			drawMeteor();
			return;
		}
		// Scattered trailing stardust dot particles (small red/amber shooting star)
		noStroke();
		rectMode(CENTER);
		for(int i = 0; i < m_pMax; i++) {
			if(m_plife[i] <= 0) continue;
			float ratio = 1.0 - float(m_page[i]) / float(m_plife[i]);
			int alpha = int(ratio * 225);
			int px = int(m_px[i] / 2.0) * 2;
			int py = int(m_py[i] / 2.0) * 2;
			if((i % 3) == 0) {
				fill(whitenColor(color(255, 245, 210), 0.80), alpha);
			}
			else if((i % 3) == 1) {
				fill(whitenColor(color(255, 195, 80), 0.80), alpha);
			}
			else {
				fill(whitenColor(color(255, 85, 75), 0.80), alpha);
			}
			rect(px, py, 2, 2);
		}

		// World-space drop shadow (small brush-tip silhouette, bottom-right offset)
		pushMatrix();
		translate(m_x + 11, m_y + 11);
		rotate(m_angle);
		noStroke();
		fill(whitenColor(color(32, 32, 32), 0.84), 165);
		ellipse(4, 0, 12, 12);
		triangle(4, -6, 4, 6, -17, 0);
		popMatrix();

		// Small red/gold brush-tip shooting star body
		pushMatrix();
		translate(m_x, m_y);
		rotate(m_angle);
		noStroke();
		float pulse = 1.5 + (m_age % 3) * 1.5;
		// Outer crimson-red flame glow
		fill(whitenColor(color(255, 75, 65), 0.82), 230);
		ellipse(4, 0, 12, 12);
		triangle(4, -6, 4, 6, -18 - pulse, 0);
		// Mid warm gold-amber flame
		fill(whitenColor(color(255, 200, 85), 0.82), 240);
		ellipse(4.5, 0, 8, 8);
		triangle(4.5, -4, 4.5, 4, -12 - pulse * 0.6, 0);
		// Bright warm-white core
		fill(255, 248, 225);
		ellipse(5, 0, 4, 4);
		popMatrix();
		stroke(48);
	}

	void drawMeteor()
	{
		// Scattered trailing stardust dot particles
		noStroke();
		rectMode(CENTER);
		for(int i = 0; i < m_pMax; i++) {
			if(m_plife[i] <= 0) continue;
			float ratio = 1.0 - float(m_page[i]) / float(m_plife[i]);
			int alpha = int(ratio * 240);
			int px = int(m_px[i] / 2.0) * 2;
			int py = int(m_py[i] / 2.0) * 2;
			int sz = (ratio > 0.55 && (i % 3 == 0)) ? 4 : 2;
			if((i % 3) == 0) {
				fill(whitenColor(color(220, 248, 255), 0.80), alpha);
			}
			else if((i % 3) == 1) {
				fill(whitenColor(color(95, 200, 255), 0.80), alpha);
			}
			else {
				fill(whitenColor(color(45, 115, 255), 0.80), alpha);
			}
			rect(px, py, sz, sz);
		}

		// World-space drop shadow (brush-tip silhouette, bottom-right offset)
		pushMatrix();
		translate(m_x + 14, m_y + 14);
		rotate(m_angle);
		noStroke();
		fill(whitenColor(color(24, 24, 24), 0.84), 155);
		ellipse(8, 0, 22, 22);
		triangle(8, -11, 8, 11, -30, 0);
		popMatrix();

		// Brush-tip blue-flame shooting star body (~2x missile scale)
		pushMatrix();
		translate(m_x, m_y);
		rotate(m_angle);
		noStroke();
		float pulse = (m_age < 55) ? (4.0 + sin(m_age * 0.45) * 4.0) : (2.0 + (m_age % 3) * 2.0);
		// Outer deep blue flame glow
		fill(whitenColor(color(45, 130, 255), 0.82), 225);
		ellipse(8, 0, 23, 23);
		triangle(8, -11.5, 8, 11.5, -34 - pulse * 1.8, 0);
		// Mid bright cyan-blue flame
		fill(whitenColor(color(120, 220, 255), 0.82), 240);
		ellipse(9, 0, 15, 15);
		triangle(9, -7.5, 9, 7.5, -22 - pulse, 0);
		// Bright ice-white core
		fill(238, 252, 255);
		ellipse(10, 0, 8, 8);
		popMatrix();
		stroke(48);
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


