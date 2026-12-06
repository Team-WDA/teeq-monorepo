package kr.co.teeq.api.admin.application.view;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;

class AdminTabsTest {

    @Test
    void logs는_BE_AI_탭을_순서대로_돌려준다() {
        List<AdminTab> tabs = AdminTabs.logs();

        assertThat(tabs).extracting(AdminTab::key).containsExactly("backend", "ai");
        assertThat(tabs).extracting(AdminTab::label).containsExactly("BE", "AI");
        assertThat(tabs).extracting(AdminTab::path)
            .containsExactly("/admin/logs?source=BACKEND", "/admin/logs?source=AI");
    }

}
