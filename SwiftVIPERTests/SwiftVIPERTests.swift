import XCTest
import UIKit
@testable import SwiftVIPER

final class SwiftVIPERTests: XCTestCase {
    func testRepositoryWithoutDescriptionDoesNotDiscardSearchResults() throws {
        let json = """
        {"items":[
          {"id":1,"full_name":"owner/one","description":null,"stargazers_count":2,"html_url":"https://github.com/owner/one"},
          {"id":2,"full_name":"owner/two","description":"A description","stargazers_count":3,"html_url":"https://github.com/owner/two"},
          {"id":3,"full_name":"owner/three","stargazers_count":0,"html_url":"https://github.com/owner/three"}
        ]}
        """
        let response = try JSONDecoder().decode(SearchRepositoriesResponse.self, from: Data(json.utf8))
        XCTAssertEqual(response.items.count, 3)
        XCTAssertNil(response.items[0].description)
        XCTAssertEqual(response.items[1].description, "A description")
        XCTAssertNil(response.items[2].description)
    }

    func testFailureAllowsRetryOfTheSamePage() {
        let harness = makeHarness()
        harness.presenter.viewDidLoad()
        harness.presenter.onErrorSearch(error: URLError(.notConnectedToInternet))
        XCTAssertFalse(harness.entities.searchApiState.isFetching)
        XCTAssertEqual(harness.entities.searchApiState.pageCount, 1)
        XCTAssertEqual(harness.view.errors.count, 1)
        XCTAssertEqual(harness.view.indicators.last, false)
        harness.presenter.onReachBottom()
        XCTAssertEqual(harness.api.requests.map { $0.page }, [1, 1])
        XCTAssertTrue(harness.entities.searchApiState.isFetching)
    }

    func testFailedLaterPageDoesNotDiscardExistingResults() {
        let harness = makeHarness()
        harness.presenter.viewDidLoad()
        harness.presenter.onSuccessSearch(res: SearchRepositoriesResponse(items: [repository]))
        harness.presenter.onReachBottom()
        harness.presenter.onErrorSearch(error: URLError(.timedOut))
        harness.presenter.onReachBottom()
        XCTAssertEqual(harness.api.requests.map { $0.page }, [1, 2, 2])
        XCTAssertEqual(harness.entities.gitHubRepositories.map { $0.id }, [1])
    }

    func testEmptyPageStopsFurtherRequests() {
        let harness = makeHarness()
        harness.presenter.viewDidLoad()
        harness.presenter.onSuccessSearch(res: SearchRepositoriesResponse(items: []))
        harness.presenter.onReachBottom()
        harness.presenter.onReachBottom()
        XCTAssertEqual(harness.api.requests.count, 1)
        XCTAssertFalse(harness.entities.searchApiState.hasMorePages)
        XCTAssertFalse(harness.entities.searchApiState.isFetching)
    }

    func testRepeatedScrollEventsDoNotStartOverlappingRequests() {
        let harness = makeHarness()
        harness.presenter.viewDidLoad()
        harness.presenter.onReachBottom()
        harness.presenter.onReachBottom()
        XCTAssertEqual(harness.api.requests.count, 1)
        XCTAssertEqual(harness.view.indicators, [true])
    }

    func testSuccessIsDeliveredToPresenterOnMainThread() {
        let completion = expectation(description: "Main-thread success")
        let harness = makeHarness()
        harness.view.onReload = {
            XCTAssertTrue(Thread.isMainThread)
            completion.fulfill()
        }
        harness.presenter.viewDidLoad()
        let success = harness.api.success
        let response = SearchRepositoriesResponse(items: [repository])
        DispatchQueue.global().async { success?(response) }
        wait(for: [completion], timeout: 2)
        XCTAssertEqual(harness.entities.gitHubRepositories.count, 1)
    }

    func testErrorIsDeliveredToPresenterOnMainThread() {
        let completion = expectation(description: "Main-thread error")
        let harness = makeHarness()
        harness.view.onError = {
            XCTAssertTrue(Thread.isMainThread)
            completion.fulfill()
        }
        harness.presenter.viewDidLoad()
        let failure = harness.api.failure
        DispatchQueue.global().async { failure?(URLError(.timedOut)) }
        wait(for: [completion], timeout: 2)
        XCTAssertFalse(harness.entities.searchApiState.isFetching)
    }

    func testCompletionAfterViewIsReleasedDoesNotCrash() {
        let api = SearchStub()
        let interactor = ListInteractor(api: api)
        let entities = ListEntities(entryEntity: ListEntryEntity(language: "Swift"))
        weak var releasedView: ViewSpy?
        let presenter: ListPresenter = autoreleasepool {
            let view = ViewSpy()
            releasedView = view
            return ListPresenter(entities: entities, view: view,
                                 dependencies: (interactor, ListRouterOutput(view)))
        }
        // UIKit may autorelease the controller during initialization. Drain that
        // pool before verifying that the presenter and router do not retain it.
        XCTAssertNil(releasedView)
        presenter.onSuccessSearch(res: SearchRepositoriesResponse(items: [repository]))
        presenter.onErrorSearch(error: URLError(.cancelled))
        XCTAssertEqual(entities.gitHubRepositories.count, 1)
    }

    func testNonHTTPResponseReturnsAnErrorInsteadOfCrashing() throws {
        let url = try XCTUnwrap(URL(string: "https://example.com"))
        let response = URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
        XCTAssertEqual(ApiTask.check(response: response)?.code, ApiError.recieveNonHttpResponse.rawValue)
    }

    func testHTTPStatusValidationKeepsStatusCode() throws {
        let url = try XCTUnwrap(URL(string: "https://example.com"))
        let success = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        let failure = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil))
        XCTAssertNil(ApiTask.check(response: success))
        XCTAssertEqual(ApiTask.check(response: failure)?.userInfo["statusCode"] as? Int, 403)
        XCTAssertEqual(ApiTask.check(response: nil)?.code, ApiError.recieveNilResponse.rawValue)
    }

    private var repository: GitHubRepository {
        return GitHubRepository(id: 1, fullName: "owner/repo", description: nil,
                                stargazersCount: 0, url: "https://github.com/owner/repo")
    }

    private func makeHarness() -> (presenter: ListPresenter, entities: ListEntities, api: SearchStub, view: ViewSpy) {
        let api = SearchStub()
        let interactor = ListInteractor(api: api)
        let view = ViewSpy()
        let entities = ListEntities(entryEntity: ListEntryEntity(language: "Swift"))
        let presenter = ListPresenter(entities: entities, view: view,
                                      dependencies: (interactor, ListRouterOutput(view)))
        interactor.presenter = presenter
        return (presenter, entities, api, view)
    }
}

private final class SearchStub: GitHubSearching {
    var requests: [GitHubApi.SearchLanguageRequest] = []
    var success: ((SearchRepositoriesResponse) -> Void)?
    var failure: ((Error) -> Void)?

    func search(with request: GitHubApi.SearchLanguageRequest,
                onSuccess: @escaping (SearchRepositoriesResponse) -> Void,
                onError: @escaping (Error) -> Void) {
        requests.append(request)
        success = onSuccess
        failure = onError
    }
}

private final class ViewSpy: UIViewController, Viewable, ListViewInputs {
    var indicators: [Bool] = []
    var errors: [Error] = []
    var onReload: (() -> Void)?
    var onError: (() -> Void)?

    func configure(entities: ListEntities) {}
    func reloadTableView(tableViewDataSource: ListTableViewDataSource) { onReload?() }
    func indicatorView(animate: Bool) { indicators.append(animate) }
    func showSearchError(_ error: Error) {
        errors.append(error)
        onError?()
    }
}
